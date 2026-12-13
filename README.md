# Monte Carlo Simulation

PERF - 2026

Estimativa de $\pi$ por Monte Carlo: sorteia $N$ pontos $(x,y)$ em $[-1, 1] \times [-1, 1]$ e conta os $M$ que satisfazem $x^2 + y^2 \leq 1$; a estimativa é $\hat{\pi} = 4M/N$. O mesmo fonte gera a versão paralela (OpenMP) e a sequencial.

## Como reproduzir

Pré-requisito: [Nix](https://nixos.org/) com flakes habilitados.

```bash
nix develop            # gcc, make, R, pandoc, LaTeX
make run SESSAO=1      # compila, gera o plano e mede (450 execuções) em dados/S1/
make pontos            # pontos de uma execução pequena, para os gráficos
make analise           # relatorio/analise.html e figuras/
make relatorio slides
make tarball          # lucas_machado_03.tgz para a entrega
```

Medir na tomada, com o governor em `performance` e a máquina ociosa. `scripts/mede_sessoes.sh` mede as três sessões, espaçadas em 40 min, e commita cada uma.
`make resumo` mostra o que foi medido em cada sessão (sistema, início, intervalo, plano e código; mesmo plano e mesmo código são comparáveis). `make versiona-dados` grava `dados/SHA256SUMS` (um hash SHA-256 por arquivo de dados e do código de coleta) e commita; `make verificar-dados` confere. `make rerun SESSAO=k` refaz uma sessão (guarda a anterior como `.anterior`). `make clean` não apaga `dados/`; `make distclean` apaga.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `src/monte_carlo.cpp` | objeto computacional (C++ / OpenMP) |
| `scripts/gera_layout.R` | projeto experimental (DOE) |
| `scripts/executor.sh` | executa o plano de uma sessão |
| `scripts/registra_ambiente.sh` | registra hardware e software na medição |
| `dados/S<k>/` | plano, resultados e ambiente de cada sessão |
| `analise.Rmd` | análise literal |
| `relatorio/`, `slides/` | relatório (ACM) e apresentação |
| `historico/entrega02/` | arquivos Org e PDFs da etapa 2 |

Uso direto: `./bin/monte_carlo <N> <Threads> <Repeticao> <Semente> [pontos.csv]`. A sequencial, `bin/monte_carlo_seq`, só aceita 1 thread.


## Execução Fedora

```sh
    rm -rf /tmp/fedora && git clone -q ~/git/monte_carlo /tmp/fedora && cd /tmp/fedora
    powerprofilesctl set performance        # e na tomada
    systemd-inhibit --what=sleep:idle bash -c '
    for k in 1 2 3; do
      [ $k -gt 1 ] && sleep 240
      make run SESSAO=$k
    done
    make pontos' 2>&1 | tee ~/medicao_fedora.log
```