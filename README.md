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
make test      # Confere o efeito da semente sobre a contagem.
make input     # Prepara o plano em dados/input_experimentos.csv.
make run       # Executa a bateria se o CSV de resultados ainda não existir.
make analise   # Renderiza analise.Rmd com os dados coletados.
```

A análise usa o formato HTML definido no caderno da entrega 02. O alvo `make analise` lê `dados/input_experimentos.csv`, `dados/output_resultados.csv` e `dados/ambiente.txt`, gera `relatorio/analise.html` e grava os gráficos em `figuras/`. Se faltar um arquivo da coleta, o comando informa qual e encerra.

Durante as medições, deixe a máquina ociosa. Compile os documentos antes ou depois da bateria, ou em outra máquina. O comando `make rerun` refaz a coleta e guarda o CSV de resultados anterior com o sufixo `.anterior`. Para preservar o ambiente e o plano originais, arquive a pasta de dados antes de repetir a bateria.

A execução direta após `make compile` segue a ordem dos argumentos abaixo.

```sh
./bin/monte_carlo 1000000 1 3 585766320
```

Os argumentos indicam a quantidade de pontos, o número de threads, a repetição e a semente opcional.

## Limpeza e empacotamento

- `make clean` remove os arquivos gerados pelo Makefile e conserva os dados, fontes, logotipos e PDFs históricos.
- **`make distclean` também apaga a pasta de dados inteira.**
- `make tgz` cria `lucas_machado_03.tgz` com a pasta raiz `entrega03/`, os fontes, os PDFs presentes e os CSVs, o registro de ambiente e os gráficos disponíveis. O comando usa GNU tar. No macOS com GNU tar instalado como gtar, use `make tgz TAR=gtar`.

Para incluir os dois PDFs atualizados no pacote, execute `make && make tgz`. Antes da entrega final, revise os resultados e complete a declaração de uso de IA conforme o item 5.3 do enunciado.
