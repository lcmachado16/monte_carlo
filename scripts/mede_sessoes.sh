#!/bin/bash
# Mede as tres sessoes, espacadas em 40 min, e commita cada uma.
# nohup systemd-inhibit --what=sleep:idle scripts/mede_sessoes.sh > ~/medicao.log 2>&1 &
cd "$(dirname "$0")/.."
M=${MAQUINA:-$(hostname -s)}
for k in 1 2 3; do
  [ -f dados/$M/S$k/output_resultados.csv ] && continue
  [ $k -gt 1 ] && sleep 2400
  make run SESSAO=$k && git add dados && git commit -qm "Dados: sessão $k" || exit 1
done
[ -f dados/pontos.csv ] || { make pontos && git add dados && git commit -qm "Dados: pontos"; }
