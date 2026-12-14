# Monte Carlo com OpenMP

Trabalho final de Análise de Desempenho (CMP223), etapa 3. O objetivo é medir como o tempo de uma estimativa de $\pi$ por Monte Carlo, em C++ com OpenMP, varia com o número de pontos $N$ e o número de *threads* $p$.

## Arquivos para avaliação

| Arquivo | Conteúdo |
|---|---|
| `docs/relatorio/relatorio.pdf` | relatório (modelo ACM) |
| `docs/slides/slides.pdf` | apresentação |
| `docs/analise.html` | caderno da análise: código R, verificações e gráficos |

Os três estão no *tarball* de entrega (`lucas_machado_03.tgz`). No repositório `git` eles não são versionados: `make` os gera a partir dos dados.

## Diretórios

| Caminho | Conteúdo |
|---|---|
| `src/monte_carlo.cpp` | programa medido; sem `-fopenmp`, o mesmo fonte gera a versão sequencial |
| `scripts/` | plano (`gera_layout.R`), medição (`executor.sh`, `registra_ambiente.sh`), sessões (`mede_sessoes.sh`) e resumo (`resumo_dados.sh`) |
| `dados/debian/S<k>/` | sessão $k$ na máquina principal: plano, resultados, `ambiente.txt` e `lscpu.txt` |
| `dados/fedora/S<k>/` | as mesmas sessões na segunda máquina |
| `dados/estendido/S<k>/` | plano estendido na máquina principal: $N$ até $10^9$, $p$ de 1 a 12 |
| `dados/pontos.csv` | pontos de uma execução pequena, para os gráficos |
| `dados/SHA256SUMS` | *hashes* dos dados e do código de coleta |
| `analise.Rmd` | análise em R Markdown |
| `docs/relatorio/`, `docs/slides/` | fontes LaTeX do relatório (`acmart`) e dos slides (tema do INF) |
| `docs/figuras/`, `docs/analise.html` | gerados por `make` |
| `Makefile`, `flake.nix` | comandos do projeto e ambiente Nix |

## Fluxo do projeto

1. **Plano.** `scripts/gera_layout.R` gera o plano de uma sessão: fatorial completo (9 combinações de versão e *threads* × 5 valores de $N$ × 10 repetições = 450 execuções), em ordem aleatória e com uma semente por execução.
2. **Medição.** `scripts/executor.sh` registra o ambiente, faz um aquecimento descartado e roda cada linha do plano como um processo separado.
3. **Sessões.** `make sessoes` mede o plano em várias sessões espaçadas no tempo e faz um *commit* por sessão.
4. **Versionamento.** Os dados brutos entram no `git` com `dados/SHA256SUMS`, um *hash* por arquivo de dados e do código de coleta.
5. **Análise.** `analise.Rmd` confere as execuções contra o plano, calcula as métricas e gera o caderno, as figuras e `docs/figuras/numeros.tex`.
6. **Texto.** Relatório e slides leem os números de `numeros.tex`; nenhum valor é digitado à mão.
7. **Entrega.** `make tarball` executa o que estiver pendente, confere os *hashes* e empacota.

## Metodologia

- **Fatorial completo.** Todas as combinações de versão, $p$ e $N$, com 10 repetições: os efeitos de $N$ e de $p$ são estimados sem se confundirem.
- **Ordem aleatória.** Uma deriva da máquina (temperatura, frequência) se espalha por todas as configurações, em vez de pesar sobre uma só.
- **Sessões espaçadas.** Execuções seguidas compartilham o estado da máquina e não são réplicas independentes. Por isso o plano é medido em 3 sessões, cada uma com outra ordem e outras sementes, e a variação entre sessões é medida.
- **Sementes.** Cada execução tem a sua, distinta em todo o experimento. Com a mesma semente, a sequencial e a paralela com 1 *thread* sorteiam os mesmos pontos, e a diferença de tempo isola o custo do OpenMP.
- **Ambiente controlado.** Na tomada, *governor* `performance`, máquina ociosa e afinidade fixa (`OMP_PLACES=cores`, `OMP_PROC_BIND=close`).
- **Incerteza explícita.** Toda média vem com IC de 95% ou desvio-padrão; o *speedup* tem IC pelo método delta.
- **Modelo validado fora do ajuste.** $\log T = \beta_0 + \beta_N \log N + \beta_p \log p$ é ajustado com $p \in \{1, 2, 4, 6\}$ e testado em $p \in \{3, 5\}$ (interpolação) e $p \in \{8, 12\}$ (SMT).
- **Segunda máquina.** O mesmo plano, com as mesmas sementes, foi medido em outra máquina (Fedora), e os ambientes se comparam execução a execução.

## Boas práticas adotadas

- Cada etapa é um alvo do `Makefile`; `make tarball` refaz a entrega a partir dos dados.
- Dados brutos versionados, um *commit* por sessão; `make run` não sobrescreve uma sessão já medida.
- Integridade conferida por `make verificar-dados`; o *tarball* só é gerado se os *hashes* conferirem.
- Cada sessão registra o próprio ambiente: CPU, sistema, compilador, *governor*, energia, carga, comando usado, intervalo e versão do código.
- O caderno valida cada execução contra o plano (versão, $N$, $p$, semente) e testa $\widehat{\pi}$ contra o desvio esperado $\sigma(N)$.
- Números, figuras e tabelas do texto são regenerados a cada `make`.
- Gráficos em escala linear com origem em zero; escala logarítmica só no erro × $N$.
- O *tarball* parte de um clone raso do último *commit* (`git clone --depth 1`) e recebe os PDFs gerados.

## Como reproduzir

Pré-requisitos: [Nix](https://nixos.org/) com *flakes* (`nix develop`) ou, sem Nix, g++ com OpenMP, R (`dplyr`, `tidyr`, `readr`, `ggplot2`, `scales`, `rmarkdown`), pandoc e TeX Live com `acmart` e `beamer`. No macOS: R com esses pacotes, `brew install pandoc` e MacTeX.

```bash
make compile      # bin/monte_carlo (OpenMP) e bin/monte_carlo_seq (sequencial)
make              # caderno, figuras, relatório e slides, a partir dos dados versionados
make tarball      # lucas_machado_03.tgz
```

Os dados já estão no repositório, e `make` não mede nada de novo. Para medir de novo, recomenda-se um clone, com `dados/*/S*` apagado antes, na tomada, com *governor* `performance` e máquina ociosa:

```bash
make sessoes INTERVALO_EM_MINUTOS=40 NUMERO_DE_SESSOES=3   # padrão: 5 min e 3 sessões
```

## Detalhes

### Sessões e máquinas

- `dados/<máquina>/S<k>/`: a máquina é o `hostname` (ou `MAQUINA=nome`). A sessão $k$ usa a semente `20260809 + k` para o plano, então tem a mesma ordem e as mesmas sementes em qualquer máquina.
- Na máquina principal, as sessões tiveram 40 min de intervalo; na segunda, 4 min.
- Uma sessão isolada: `make run SESSAO=k`. Refazer: `make rerun SESSAO=k` (a anterior fica como `.anterior`).
- A análise principal usa `dados/debian/` (`make PRINCIPAL=debian`); a outra máquina entra no apêndice B.
- `make resumo` lista, por sessão, sistema, início, intervalo, minutos desde a anterior e os *hashes* do plano e do código: mesmo plano e mesmo código, sessões comparáveis.

Na segunda máquina, as sessões foram medidas num clone e copiadas de volta:

```bash
git clone -q ~/git/monte_carlo /tmp/fedora && cd /tmp/fedora && rm -rf dados/*/S*
make sessoes INTERVALO_EM_MINUTOS=4
cp -r /tmp/fedora/dados/fedora ~/git/monte_carlo/dados/
```

### Plano estendido

Medido num clone, com `n_pontos <- 10^(4:9)` e `n_threads <- 1:12` em `scripts/gera_layout.R` e `make sessoes INTERVALO_EM_MINUTOS=4 MAQUINA=extra`; as sessões foram copiadas para `dados/estendido/`. A análise principal não usa esses dados; o caderno e o relatório os mostram em apêndice.

### Uso direto

`./bin/monte_carlo <N> <Threads> <Repeticao> <Semente> [pontos.csv]`. A sequencial, `bin/monte_carlo_seq`, só aceita 1 *thread*. `make clean` não apaga `dados/`; `make distclean` apaga.

## Perguntas do estudo

1. A partir de que $N$ paralelizar compensa?
2. Quanto se ganha até os núcleos físicos e além deles, com SMT?
3. Quanto custa o próprio OpenMP?
