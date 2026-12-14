#!/bin/bash
# Mede NUMERO_DE_SESSOES sessoes (padrao 3), espacadas em INTERVALO_EM_MINUTOS minutos (padrao 40), e commita cada uma.
# Uso: make sessoes INTERVALO_EM_MINUTOS=40 NUMERO_DE_SESSOES=3
cd "$(dirname "$0")/.."
M=${MAQUINA:-$(hostname -s)}
export INTERVALO_EM_MINUTOS=${INTERVALO_EM_MINUTOS:-40}
export NUMERO_DE_SESSOES=${NUMERO_DE_SESSOES:-3}
export COMANDO=${COMANDO:-"scripts/mede_sessoes.sh (INTERVALO_EM_MINUTOS=$INTERVALO_EM_MINUTOS NUMERO_DE_SESSOES=$NUMERO_DE_SESSOES)"}
for k in $(seq 1 "$NUMERO_DE_SESSOES"); do
  [ -f dados/$M/S$k/output_resultados.csv ] && continue
  [ $k -gt 1 ] && sleep $((INTERVALO_EM_MINUTOS * 60))
  make run SESSAO=$k && git add dados && git commit -qm "Dados: sessão $k" || exit 1
done
[ -f dados/pontos.csv ] || { make pontos && git add dados && git commit -qm "Dados: pontos"; }
