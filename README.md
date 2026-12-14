# Monte Carlo Simulation

PERF - 2026

Estimativa de $\pi$ por Monte Carlo: sorteia $N$ pontos $(x,y)$ em $[-1, 1] \times [-1, 1]$ e conta os $M$ que satisfazem $x^2 + y^2 \leq 1$; a estimativa é $\hat{\pi} = 4M/N$. O mesmo fonte gera a versão paralela (OpenMP) e a sequencial. O trabalho mede como o tempo varia com $N$ e com o número de threads.

## Fluxo de trabalho

1. **Plano.** `scripts/gera_layout.R` gera o plano de uma sessão: fatorial completo (versão e threads × $N$ × 10 repetições, 450 execuções) em ordem aleatória, com uma semente por execução.
2. **Medição.** `scripts/executor.sh` registra o ambiente (`ambiente.txt`), faz um aquecimento e roda cada linha do plano como um processo, gravando os resultados.
3. **Sessões.** O plano é medido em três sessões espaçadas no tempo (`make sessoes INTERVALO_EM_MINUTOS=<min> NUMERO_DE_SESSOES=<n>`), porque execuções seguidas não são réplicas independentes.
4. **Versionamento.** Os dados entram no git junto com `dados/SHA256SUMS`, um hash SHA-256 por arquivo de dados e do código de coleta.
5. **Análise.** `analise.Rmd` valida cada execução contra o plano e gera o caderno (`docs/analise.html`), as figuras e `docs/figuras/numeros.tex`. O relatório e os slides leem os números desse arquivo; nenhum é digitado à mão.
6. **Entrega.** `make tarball` cria `lucas_machado_03.tgz`.

## Como reproduzir

Pré-requisito: [Nix](https://nixos.org/) com flakes (`nix develop`). Sem Nix: g++ com OpenMP, R (`dplyr`, `tidyr`, `readr`, `ggplot2`, `scales`, `rmarkdown`), pandoc e TeX Live com `acmart` e `beamer`.

```bash
make compile                # bin/monte_carlo (OpenMP) e bin/monte_carlo_seq (sequencial)
make sessoes INTERVALO_EM_MINUTOS=40 NUMERO_DE_SESSOES=3  # 40 min entre sessões, um commit por sessão
make                        # caderno, figuras, relatório e slides
make tarball                # versiona dados novos, gera tudo, confere os hashes e empacota
```

Medir na tomada, com o governor em `performance` e a máquina ociosa. Uma sessão isolada: `make run SESSAO=k`.
Os dados medidos já estão no repositório, e `make run` não refaz uma sessão existente: para medir de novo, usar um clone e apagar antes `dados/*/S*`.

## Sessões e máquinas

- `dados/<máquina>/S<k>/` é a sessão $k$ medida na máquina (o `hostname`, ou `make run MAQUINA=nome`). O $k$ identifica o plano: a sessão $k$ usa a semente `20260809 + k`, então tem sempre a mesma ordem e as mesmas sementes, em qualquer máquina.
- Refazer uma sessão: `make rerun SESSAO=k` (a anterior fica como `.anterior`). Mais sessões: $k = 4, 5, \ldots$
- A análise principal usa `dados/debian/` (`make PRINCIPAL=debian`); `dados/fedora/` entra no apêndice B do caderno e do relatório. Como as sementes coincidem, as execuções se comparam uma a uma.
- Cada `ambiente.txt` registra o comando que disparou a sessão (`COMANDO`) e o intervalo e o número de sessões configurados (`INTERVALO_MIN`, `NUMERO_DE_SESSOES`).
- `make resumo` mostra, para cada sessão, o sistema, o início, o intervalo configurado, os minutos desde a sessão anterior e dois *hashes*: do plano e do código medido. Mesmo plano e mesmo código: sessões comparáveis.
- `make verificar-dados` confere os dados contra `dados/SHA256SUMS`.

Na segunda máquina, as sessões foram medidas num clone, com 4 min de intervalo, e copiadas de volta:

```bash
git clone -q ~/git/monte_carlo /tmp/fedora && cd /tmp/fedora && rm -rf dados/*/S*
make sessoes INTERVALO_EM_MINUTOS=4
cp -r /tmp/fedora/dados/fedora ~/git/monte_carlo/dados/
```

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `src/monte_carlo.cpp` | objeto computacional (C++ / OpenMP) |
| `scripts/` | plano, execução, registro do ambiente, sessões e resumo |
| `dados/debian/S<k>/` | plano, resultados e ambiente de cada sessão (máquina principal) |
| `dados/fedora/S<k>/` | as mesmas sessões na segunda máquina |
| `dados/pontos.csv` | pontos de uma execução pequena, para os gráficos |
| `dados/SHA256SUMS` | *hashes* dos dados e do código de coleta |
| `analise.Rmd` | análise literal |
| `docs/relatorio/`, `docs/slides/` | relatório (ACM) e apresentação |
| `docs/figuras/`, `docs/analise.html` | gerados por `make`: figuras, números, tabelas e o caderno renderizado |

Uso direto: `./bin/monte_carlo <N> <Threads> <Repeticao> <Semente> [pontos.csv]`. A sequencial, `bin/monte_carlo_seq`, só aceita 1 thread. `make clean` não apaga `dados/`; `make distclean` apaga.
