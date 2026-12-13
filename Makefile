CXX      = g++
RSCRIPT  = LC_ALL=C.UTF-8 Rscript
CXXFLAGS = -fopenmp -O3
TARGET   = bin/monte_carlo
SEQ      = bin/monte_carlo_seq
SRC      = src/monte_carlo.cpp

SCRIPT_R_INPUT = scripts/gera_layout.R
SCRIPT_SHELL   = scripts/executor.sh
# Cada sessao fica em dados/S<k>/: make run SESSAO=2
SESSAO        ?= 1
DIR_SESSAO     = dados/S$(SESSAO)
INPUT_CSV      = $(DIR_SESSAO)/input_experimentos.csv
OUTPUT_CSV     = $(DIR_SESSAO)/output_resultados.csv

RMD_FILE = analise.Rmd
LATEXMK  ?= latexmk
LATEXFLAGS = -pdf -file-line-error -halt-on-error -interaction=nonstopmode -outdir=.build

ENTREGA = 03
AUTOR   = lucas_machado
TGZ     = $(AUTOR)_$(ENTREGA).tgz

.PHONY: all dirs compile input run rerun pontos analise relatorio slides clean distclean tarball tgz compress

all: relatorio slides

dirs:
	mkdir -p bin dados figuras

$(TARGET): $(SRC) | dirs
	$(CXX) $(SRC) -o $(TARGET) $(CXXFLAGS)
$(SEQ): $(SRC) | dirs
	$(CXX) $(SRC) -o $(SEQ) -O3
compile: $(TARGET) $(SEQ)

# Plano e resultados so sao gerados se nao existirem: o que foi medido nao muda.
$(INPUT_CSV): | $(SCRIPT_R_INPUT) dirs
	SESSAO=$(SESSAO) $(RSCRIPT) $(SCRIPT_R_INPUT)
input: $(INPUT_CSV)

$(OUTPUT_CSV): | $(TARGET) $(SEQ) $(INPUT_CSV)
	SESSAO=$(SESSAO) bash $(SCRIPT_SHELL) $(INPUT_CSV) $(OUTPUT_CSV)
run: $(OUTPUT_CSV)
	@echo "Sessao $(SESSAO) medida em $$(sed -n 's/^DATA=//p' $(DIR_SESSAO)/ambiente.txt): $(OUTPUT_CSV) (refazer: make rerun SESSAO=$(SESSAO))"

rerun:
	@if [ -f $(OUTPUT_CSV) ]; then mv $(OUTPUT_CSV) $(OUTPUT_CSV).anterior; echo "Anterior salvo em $(OUTPUT_CSV).anterior"; fi
	$(MAKE) $(OUTPUT_CSV)

# Pontos de uma execucao pequena, para os graficos (nao entra na analise de tempo)
PONTOS_CSV = dados/pontos.csv
$(PONTOS_CSV): | $(TARGET)
	./$(TARGET) 10000 4 1 2026 $(PONTOS_CSV) > /dev/null
pontos: $(PONTOS_CSV)

# Relatorio e slides leem figuras e numeros gerados pelo caderno.
figuras/numeros.tex: $(RMD_FILE) $(wildcard dados/S*/output_resultados.csv dados/fedora/S*/output_resultados.csv)
	$(MAKE) analise
relatorio: relatorio/relatorio.tex relatorio/acmart.cls figuras/numeros.tex
slides: figuras/numeros.tex slides/slides.tex slides/beamerthemeINF.sty slides/logos/inf-logo-fundo-claro.pdf slides/logos/inf-logo-fundo-escuro.pdf

relatorio slides:
	cd $@ && $(LATEXMK) $(LATEXFLAGS) $@.tex
	cp $@/.build/$@.pdf $@/$@.pdf
	@echo "Gerado: $@/$@.pdf"

analise: $(RMD_FILE)
	@ls dados/S*/output_resultados.csv > /dev/null 2>&1 || { echo "Sem dados: make run SESSAO=1"; exit 1; }
	mkdir -p relatorio figuras
	$(RSCRIPT) -e "rmarkdown::render('$(RMD_FILE)', output_dir = 'relatorio')"

clean:
	rm -rf bin/ figuras/ analise_cache/ relatorio/.build/ slides/.build/
	rm -f relatorio/relatorio.pdf slides/slides.pdf relatorio/analise.html

# Apaga tambem as medicoes.
distclean: clean
	rm -rf dados/

# Tarball de entrega: clone raso do git (so o ultimo commit) mais o que e gerado
# (PDFs, caderno renderizado e figuras).
GERADOS = $(wildcard relatorio/relatorio.pdf slides/slides.pdf relatorio/analise.html figuras/*)

tgz compress: tarball
tarball:
	@test -z "$$(git status --porcelain)" || echo "Aviso: ha arquivos nao commitados (ex.: dados); o tarball leva so o ultimo commit."
	rm -rf .tarball && git clone -q --depth 1 file://$(CURDIR) .tarball/entrega$(ENTREGA)
	git -C .tarball/entrega$(ENTREGA) remote remove origin
	$(if $(GERADOS),cp --parents $(GERADOS) .tarball/entrega$(ENTREGA)/)
	tar -czf $(TGZ) -C .tarball entrega$(ENTREGA) && rm -rf .tarball
	@echo "Gerado: $(TGZ) ($$(du -h $(TGZ) | cut -f1))"
