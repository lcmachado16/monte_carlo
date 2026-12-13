#!/bin/bash
# Teste de reprodutibilidade: mesma (N,threads,semente) => mesmo M; semente outra => M outro.
E=bin/monte_carlo
a=$($E 2000000 4 1 777 | cut -d, -f4); b=$($E 2000000 4 1 777 | cut -d, -f4); c=$($E 2000000 4 1 778 | cut -d, -f4)
echo "M(777)=$a  M(777 de novo)=$b  M(778)=$c"
[ "$a" = "$b" ] && [ "$a" != "$c" ] && echo "OK: execucao deterministica." || { echo "FALHOU"; exit 1; }

# Registro dos pontos: o arquivo tem N linhas, o M recontado nele bate com o M impresso
# e gravar os pontos nao muda o sorteio.
P=$(mktemp)
m=$($E 100000 4 1 777 "$P" | cut -d, -f4); m0=$($E 100000 4 1 777 | cut -d, -f4)
mp=$(awk -F, 'NR>1 {s+=$5} END {print s}' "$P"); np=$(( $(wc -l < "$P") - 1 ))
rm -f "$P"
echo "M=$m  M sem gravar=$m0  M recontado no arquivo=$mp  pontos no arquivo=$np"
[ "$m" = "$m0" ] && [ "$m" = "$mp" ] && [ "$np" = 100000 ] && echo "OK: pontos gravados conferem." || { echo "FALHOU (pontos)"; exit 1; }
