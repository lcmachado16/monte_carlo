CXX      = g++
# UTF-8 garante acentos/π nos graficos independentemente do locale da maquina
RSCRIPT  = LC_ALL=C.UTF-8 Rscript
CXXFLAGS = -fopenmp -O3
TARGET   = bin/monte_carlo
SEQ      = bin/monte_carlo_seq
SRC      = src/monte_carlo.cpp

SCRIPT_R_INPUT = scripts/gera_layout.R
SCRIPT_SHELL   = scripts/executor.sh
# Cada sessao (bateria completa do plano) fica em dados/S<k>/: make run SESSAO=2
SESSAO        ?= 1
DIR_SESSAO     = dados/S$(SESSAO)
INPUT_CSV      = $(DIR_SESSAO)/input_experimentos.csv
OUTPUT_CSV     = $(DIR_SESSAO)/output_resultados.csv

RMD_FILE = analise.Rmd
LATEXMK  ?= latexmk
LATEXFLAGS = -pdf -file-line-error -halt-on-error -interaction=nonstopmode -outdir=.build
TAR ?= tar

ENTREGA = 03
AUTOR   = lucas_machado
TGZ     = $(AUTOR)_$(ENTREGA).tgz

.PHONY: all dirs compile input run rerun test pontos analise relatorio slides clean distclean compress tgz

# Os documentos são independentes da coleta e do ambiente de R.
all: relatorio slides

dirs:
	mkdir -p bin dados figuras

$(TARGET): $(SRC) | dirs
	$(CXX) $(SRC) -o $(TARGET) $(CXXFLAGS)
# Versao sequencial pura: o mesmo fonte, compilado sem -fopenmp
$(SEQ): $(SRC) | dirs
	$(CXX) $(SRC) -o $(SEQ) -O3
compile: $(TARGET) $(SEQ)

# O plano de uma sessao so e gerado se nao existir: ele tem de continuar igual ao
# que foi medido, mesmo que o script mude depois.
$(INPUT_CSV): | $(SCRIPT_R_INPUT) dirs
	SESSAO=$(SESSAO) $(RSCRIPT) $(SCRIPT_R_INPUT)
input: $(INPUT_CSV)

# Resultados so sao gerados se NAO existirem (prerequisitos order-only):
# mexer em timestamps (git checkout, tar) nunca dispara re-medicao.
$(OUTPUT_CSV): | $(TARGET) $(SEQ) $(INPUT_CSV)
	SESSAO=$(SESSAO) bash $(SCRIPT_SHELL) $(INPUT_CSV) $(OUTPUT_CSV)
run: $(OUTPUT_CSV)

# Refazer as medicoes de proposito (guarda a copia anterior).
rerun:
	@if [ -f $(OUTPUT_CSV) ]; then mv $(OUTPUT_CSV) $(OUTPUT_CSV).anterior; echo "Anterior salvo em $(OUTPUT_CSV).anterior"; fi
	$(MAKE) $(OUTPUT_CSV)

test: $(TARGET) $(SEQ)
	bash scripts/teste_rapido.sh

# Pontos sorteados numa execucao pequena (N = 10^4, 4 threads), para os graficos de
# pontos e de uniformidade. Nao entra na analise de tempo.
PONTOS_CSV = dados/pontos.csv
$(PONTOS_CSV): | $(TARGET)
	./$(TARGET) 10000 4 1 2026 $(PONTOS_CSV) > /dev/null
pontos: $(PONTOS_CSV)

# Os alvos são .PHONY porque as duas pastas já existem. O latexmk
# verifica as dependências e faz as passagens necessárias em cada pasta.
relatorio: relatorio/relatorio.tex relatorio/acmart.cls
slides: slides/slides.tex slides/beamerthemeINF.sty slides/logos/inf-logo-fundo-claro.pdf slides/logos/inf-logo-fundo-escuro.pdf

relatorio slides:
	cd $@ && $(LATEXMK) $(LATEXFLAGS) $@.tex
	cp $@/.build/$@.pdf $@/$@.pdf
	@echo "Gerado: $@/$@.pdf"

# O caderno da entrega 02 usa html_document. Só lê uma coleta já realizada.
analise: $(RMD_FILE)
	@for arquivo in $(INPUT_CSV) $(OUTPUT_CSV) dados/ambiente.txt; do \
		test -s "$$arquivo" || { echo "Falta $$arquivo. Restaure a coleta ou execute make run."; exit 1; }; \
	done
	mkdir -p relatorio figuras
	$(RSCRIPT) -e "rmarkdown::render('$(RMD_FILE)', output_dir = 'relatorio')"

# Preserva os fontes, os logotipos, os PDFs históricos e os dados.
clean:
	rm -rf bin/ figuras/ analise_cache/ relatorio/.build/ slides/.build/
	rm -f relatorio/relatorio.pdf slides/slides.pdf relatorio/analise.html

# Como na entrega 02, este alvo apaga as medições.
distclean: clean
	rm -rf dados/

PROJECT_FILES = Makefile .gitignore README.md flake.nix flake.lock
ORIGINAIS = analise.Rmd historico
INCLUIR = $(PROJECT_FILES) $(ORIGINAIS) src scripts relatorio slides $(wildcard dados/*.csv dados/ambiente.txt figuras/*.png)

compress: tgz
tgz:
	$(TAR) -czf $(TGZ) --exclude='.build' --exclude='*.anterior' --exclude='*.tmp' \
		--exclude='*.tgz' --exclude='*~' --exclude='.DS_Store' \
		--transform 's,^,entrega$(ENTREGA)/,' $(INCLUIR)
	@echo "Gerado: $(TGZ)"
