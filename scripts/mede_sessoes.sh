#!/bin/bash
# Mede NUMERO_DE_SESSOES sessoes (padrao 3), espacadas em INTERVALO_EM_MINUTOS minutos (padrao 5), e commita cada uma.
# Uso: make sessoes INTERVALO_EM_MINUTOS=40 NUMERO_DE_SESSOES=3
cd "$(dirname "$0")/.."
M=${MAQUINA:-$(hostname -s)}
export INTERVALO_EM_MINUTOS=${INTERVALO_EM_MINUTOS:-5}
export NUMERO_DE_SESSOES=${NUMERO_DE_SESSOES:-3}
export COMANDO=${COMANDO:-"scripts/mede_sessoes.sh (INTERVALO_EM_MINUTOS=$INTERVALO_EM_MINUTOS NUMERO_DE_SESSOES=$NUMERO_DE_SESSOES)"}

aviso() {
  echo
  echo "=================================================="
  echo "$1"
  echo "=================================================="
}

for k in $(seq 1 "$NUMERO_DE_SESSOES"); do
  if [ -f "dados/$M/S$k/output_resultados.csv" ]; then
    echo "Sessao $k ja medida em dados/$M/S$k: pulando."
    continue
  fi
  if [ "$k" -gt 1 ]; then
    volta=$(date -d "+$INTERVALO_EM_MINUTOS min" +%H:%M 2>/dev/null || date -v+"$INTERVALO_EM_MINUTOS"M +%H:%M)
    aviso "Pausa de $INTERVALO_EM_MINUTOS min. A sessao $k comeca as $volta."
    sleep $((INTERVALO_EM_MINUTOS * 60))
  fi
  if ! { make run SESSAO=$k && git add dados && git commit -qm "Dados: sessão $k"; }; then
    aviso "ERRO na sessao $k ($(date +%H:%M)). Medicao interrompida."
    exit 1
  fi
  aviso "Sessao $k de $NUMERO_DE_SESSOES concluida ($(date +%H:%M))."
done

if [ ! -f dados/pontos.csv ]; then
  make pontos && git add dados && git commit -qm "Dados: pontos"
fi

aviso "FIM DA MEDICAO: $NUMERO_DE_SESSOES sessoes em dados/$M/ ($(date '+%d/%m %H:%M')). Nada mais esta rodando."
