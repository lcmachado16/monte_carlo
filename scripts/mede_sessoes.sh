#!/bin/bash
# Mede as tres sessoes, espacadas em INTERVALO minutos (padrao 40), e commita cada uma.
# Uso: make sessoes INTERVALO=40
cd "$(dirname "$0")/.."
M=${MAQUINA:-$(hostname -s)}
export INTERVALO=${INTERVALO:-40}
export COMANDO=${COMANDO:-"scripts/mede_sessoes.sh (INTERVALO=$INTERVALO)"}
for k in 1 2 3; do
  [ -f dados/$M/S$k/output_resultados.csv ] && continue
  [ $k -gt 1 ] && sleep $((INTERVALO * 60))
  make run SESSAO=$k && git add dados && git commit -qm "Dados: sessão $k" || exit 1
done
[ -f dados/pontos.csv ] || { make pontos && git add dados && git commit -qm "Dados: pontos"; }
