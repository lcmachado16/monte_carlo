#!/bin/bash
# Executa o plano de uma sessao: bash scripts/executor.sh <entrada.csv> <saida.csv>
# (normalmente via make run SESSAO=k). Cada linha do plano vira um processo novo.
set -uo pipefail
export LC_ALL=C   # ponto decimal (em pt_BR o printf do bash esperava virgula)
INPUT_CSV="${1:-dados/S1/input_experimentos.csv}"
OUTPUT_CSV="${2:-dados/S1/output_resultados.csv}"
DIR=$(dirname "$OUTPUT_CSV")
AMBIENTE="$DIR/ambiente.txt"
TMP_CSV="${OUTPUT_CSV}.tmp"
NCOL=10   # colunas impressas pelo programa em C++

# Afinidade fixa: uma thread por nucleo fisico, em nucleos vizinhos; com mais
# threads que nucleos (8 e 12), as excedentes ocupam a segunda CPU logica (SMT).
# So vale para o binario paralelo; o sequencial ignora.
export OMP_PLACES=cores OMP_PROC_BIND=close

[ -f "$INPUT_CSV" ] || { echo "Erro: $INPUT_CSV nao encontrado (make input)."; exit 1; }
for b in bin/monte_carlo bin/monte_carlo_seq; do
    [ -x "$b" ] || { echo "Erro: $b nao encontrado (make compile)."; exit 1; }
done

TOTAL=$(( $(wc -l < "$INPUT_CSV") - 1 ))
echo "==================================================="
echo "Monte Carlo: $TOTAL execucoes | entrada: $INPUT_CSV | inicio: $(date '+%H:%M:%S')"
echo "==================================================="
echo "Registrando ambiente em $AMBIENTE"
bash scripts/registra_ambiente.sh "$AMBIENTE"
grep -E '^(CPU_MODELO|NUCLEOS_FISICOS|CPUS_LOGICAS|ENERGIA|PERFIL_ENERGIA|LOADAVG_INICIO)=' "$AMBIENTE" | sed 's/^/  /'
FEITAS=0
echo "Ordem,Versao,Freq_MHz,Repeticao,Threads,N,M,Pi_Estimado,Erro_Abs,Erro_Rel_Perc,Tempo_Execucao,Semente,Threads_Reais" > "$TMP_CSV"

echo "Aquecimento (resultado descartado)..."
bin/monte_carlo 100000000 1 0 1 > /dev/null || exit 1
SECONDS=0   # cronometro so conta as execucoes medidas

# done < <(...) evita o subshell do pipe: antes, 'exit 1' dentro de 'tail | while'
# so saia do subshell e o script ainda imprimia "concluidos com sucesso".
while IFS=',' read -r ordem versao repeticao threads n semente; do
    ordem=${ordem%$'\r'}; semente=${semente%$'\r'}
    if [ "$versao" = seq ]; then exe=bin/monte_carlo_seq; else exe=bin/monte_carlo; fi
    # Frequencia media dos nucleos logo antes da execucao (MHz)
    mhz=$(awk '/^cpu MHz/ {s += $4; n++} END {if (n) printf "%.0f", s / n; else print "NA"}' /proc/cpuinfo)
    echo -n "[$ordem/$TOTAL] $versao N=$n Threads=$threads Rep=$repeticao ... "
    if ! resultado=$("$exe" "$n" "$threads" "$repeticao" "$semente"); then
        echo "FALHA"; rm -f "$TMP_CSV"; exit 1
    fi
    if [ "$(echo "$resultado" | awk -F, '{print NF}')" -ne $NCOL ]; then
        echo "FALHA (saida inesperada: $resultado)"; rm -f "$TMP_CSV"; exit 1
    fi
    echo "$ordem,$versao,$mhz,$resultado" >> "$TMP_CSV"
    FEITAS=$((FEITAS+1))
    pi_est=$(echo "$resultado" | cut -d, -f5); t=$(echo "$resultado" | cut -d, -f8)
    restante=$(( SECONDS * (TOTAL-FEITAS) / FEITAS ))
    printf 'OK  pi=%.6f  t=%.4fs  | decorrido %ds, faltam ~%ds\n' "$pi_est" "$t" "$SECONDS" "$restante"
done < <(tail -n +2 "$INPUT_CSV")

echo "LOADAVG_FIM=$(cut -d' ' -f1-3 /proc/loadavg)" >> "$AMBIENTE"
mv "$TMP_CSV" "$OUTPUT_CSV"   # so existe saida final se tudo deu certo
echo "==================================================="
echo "Concluido: $FEITAS/$TOTAL execucoes em ${SECONDS}s -> $OUTPUT_CSV"
echo "Linhas no CSV (esperado $((TOTAL+1))): $(wc -l < "$OUTPUT_CSV")"
echo "Proximo passo: commit dos dados (git add dados && git commit)"
