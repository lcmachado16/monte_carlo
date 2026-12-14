#!/bin/bash
# Uma linha por sessao medida. Mesmo plano e mesmo codigo: sessoes comparaveis.
# plano: niveis do fatorial (versao, threads, N, repeticoes), sem as sementes.
# codigo: monte_carlo.cpp, gera_layout.R e executor.sh usados na medicao.
cd "$(dirname "$0")/.."
printf '%-16s %-14s %-16s %6s %6s %5s  %-8s %s\n' Sessao Sistema Inicio Execs Interv "Δmin" Plano Codigo
for d in dados/*/S*/; do
  [ -f "$d/output_resultados.csv" ] || continue
  v() { sed -n "s/^$1=//p" "$d/ambiente.txt"; }
  ini=$(v DATA); t=$(date -d "$ini" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%S" "${ini:0:19}" +%s)
  grupo=$(dirname "$d"); delta=-
  [ "$grupo" = "$g_ant" ] && delta=$(( (t - t_ant) / 60 )); g_ant=$grupo; t_ant=$t
  plano=$(tail -n +2 "$d/input_experimentos.csv" | cut -d, -f2,4,5 | sort | uniq -c | sha256sum | cut -c1-8)
  cod=$(v FONTE_SHA256); [ -n "$cod" ] || cod="git:$(v GIT_COMMIT)"
  printf '%-16s %-14s %-16s %6s %6s %5s  %-8s %s\n' "${d%/}" "$(v SO | cut -d' ' -f1-2)" "${ini:0:16}" \
    $(( $(wc -l < "$d/output_resultados.csv") - 1 )) "$(v INTERVALO_MIN | grep . || echo -)" "$delta" "$plano" "$cod"
done
