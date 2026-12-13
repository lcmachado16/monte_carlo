# Estimativa de π por Monte Carlo com OpenMP

Análise de Desempenho · UFRGS · 2026

Esta base da etapa 03 preserva a implementação em C++, o plano de 80 execuções e os cadernos da entrega 02. O relatório e os slides descrevem essa etapa parcial. Os dados brutos da coleta original não vieram no arquivo da entrega 02.

## Compilar os documentos

Na pasta que contém o Makefile, use GNU Make, latexmk e uma instalação atual do TeX Live ou MacTeX com pdfLaTeX. No Linux x86-64, o ambiente do projeto também pode ser carregado com `nix develop`.

```sh
make relatorio
make slides
```

| Comando | Fonte | Arquivo gerado |
|---|---|---|
| `make relatorio` | `relatorio/relatorio.tex` | `relatorio/relatorio.pdf` |
| `make slides` | `slides/slides.tex` | `slides/slides.pdf` |
| `make` ou `make all` | Ambos os fontes | Ambos os PDFs |

Cada alvo executa o latexmk em sua própria pasta. Os arquivos intermediários ficam em `.build/`. A compilação independe de R, Emacs, do executável de Monte Carlo e da pasta de dados. Os valores da etapa 02 estão nos fontes LaTeX e precisam ser atualizados após a análise da nova coleta.

O relatório usa a classe local `acmart.cls` no formato `acmsmall`. O modelo fornecido é a versão 2.21 e o item 5.1 do enunciado cita a versão 2.14. A pasta contém também o estilo bibliográfico, o fonte da classe e a licença. Para reproduzir a tipografia da ACM, instale os pacotes TeX Live `libertine`, `inconsolata` e `newtx`. Na ausência do conjunto completo, o relatório usa Latin Modern.

Os slides em Beamer 16:9 usam `slides/beamerthemeINF.sty` e os dois arquivos vetoriais de `slides/logos/`. Os gráficos e diagramas estão em TikZ no próprio fonte. Os arquivos Org e os PDFs da etapa 02 ficam em `historico/entrega02/`, como registro da etapa anterior.

## Executar e analisar o experimento

A simulação gera pares de coordenadas no quadrado $[-1,1]^2$. Se $M$ dos $N$ pontos satisfazem $x^2+y^2\leq 1$, a estimativa é $\widehat{\pi}=4M/N$.

O ambiente Nix inclui GCC com OpenMP, R, Pandoc e LaTeX. O registro de hardware da entrega 02 usa Linux. Execute apenas os passos desejados.

```sh
nix develop
make test             # Determinismo, pontos gravados e sequencial == OpenMP com 1 thread.
make run SESSAO=1     # Gera o plano da sessao 1 e executa as 450 execucoes (~4 min).
make run SESSAO=2     # Outra sessao, em outro momento (outra ordem, outras sementes).
make pontos           # Grava os pontos de uma execucao pequena em dados/pontos.csv.
make analise          # Renderiza analise.Rmd com os dados coletados.
```

Cada sessão fica em `dados/S<k>/`: o plano (`input_experimentos.csv`), os resultados (`output_resultados.csv`) e o ambiente da medição (`ambiente.txt`, `lscpu.txt`). O plano de uma sessão só é gerado se não existir, e os resultados só são medidos se ainda não existirem.

Antes de cada sessão: notebook na tomada, `powerprofilesctl set performance`, outros programas fechados e código commitado. O executor fixa a afinidade (`OMP_PLACES=cores`, `OMP_PROC_BIND=close`) e registra a frequência média dos núcleos antes de cada execução. Depois da sessão, faça o commit dos dados: `git add dados && git commit`.

O comando `make rerun SESSAO=k` refaz as medições de uma sessão e guarda o CSV de resultados anterior com o sufixo `.anterior`.

A execução direta após `make compile` segue a ordem dos argumentos abaixo.

```sh
./bin/monte_carlo 1000000 4 3 585766320            # paralela: N, threads, repeticao, semente
./bin/monte_carlo_seq 1000000 1 3 585766320        # sequencial: sempre 1 thread
./bin/monte_carlo 10000 4 1 2026 dados/pontos.csv  # grava os pontos (N <= 10^6)
```

## Limpeza e empacotamento

- `make clean` remove os arquivos gerados pelo Makefile e conserva os dados, fontes, logotipos e PDFs históricos.
- **`make distclean` também apaga a pasta de dados inteira.**
- `make tgz` cria `lucas_machado_03.tgz` com a pasta raiz `entrega03/`, os fontes, os PDFs presentes e os CSVs, o registro de ambiente e os gráficos disponíveis. O comando usa GNU tar. No macOS com GNU tar instalado como gtar, use `make tgz TAR=gtar`.

Para incluir os dois PDFs atualizados no pacote, execute `make && make tgz`. Antes da entrega final, revise os resultados e complete a declaração de uso de IA conforme o item 5.3 do enunciado.
