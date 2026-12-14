CXX      = g++
# macOS nao tem o locale C.UTF-8
UTF8     = $(if $(filter Darwin,$(shell uname)),en_US.UTF-8,C.UTF-8)
RSCRIPT  = LC_ALL=$(UTF8) Rscript
CXXFLAGS = -fopenmp -O3
TARGET   = bin/monte_carlo
SEQ      = bin/monte_carlo_seq
SRC      = src/monte_carlo.cpp

SCRIPT_R_INPUT = scripts/gera_layout.R
SCRIPT_SHELL   = scripts/executor.sh
# Cada sessao fica em dados/<maquina>/S<k>/ (maquina = hostname): make run SESSAO=2
# A analise principal usa dados/$(PRINCIPAL)/; as outras maquinas entram no apendice B.
MAQUINA       ?= $(shell hostname -s)
PRINCIPAL     ?= debian
# Sessoes do make sessoes: quantas e o intervalo entre elas (min); o comando fica em ambiente.txt
INTERVALO_EM_MINUTOS ?= 40
NUMERO_DE_SESSOES    ?= 3
COMANDO       ?= $(strip make $(MAKECMDGOALS) $(MAKEOVERRIDES))
SESSAO        ?= 1
DIR_SESSAO     = dados/$(MAQUINA)/S$(SESSAO)
INPUT_CSV      = $(DIR_SESSAO)/input_experimentos.csv
OUTPUT_CSV     = $(DIR_SESSAO)/output_resultados.csv

RMD_FILE = analise.Rmd
LATEXMK  ?= latexmk
LATEXFLAGS = -pdf -file-line-error -halt-on-error -interaction=nonstopmode -outdir=.build

ENTREGA = 03
AUTOR   = lucas_machado
PASTA   = $(AUTOR)_$(ENTREGA)
TGZ     = $(PASTA).tgz

.PHONY: all dirs compile input run rerun sessoes pontos analise relatorio slides clean distclean hashes verificar-dados versiona-dados resumo tarball tgz compress

all: relatorio slides

dirs:
	mkdir -p bin dados

$(TARGET): $(SRC) | dirs
	$(CXX) $(SRC) -o $(TARGET) $(CXXFLAGS)
$(SEQ): $(SRC) | dirs
	$(CXX) $(SRC) -o $(SEQ) -O3
compile: $(TARGET) $(SEQ)

# Plano e resultados so sao gerados se nao existirem: o que foi medido nao muda.
$(INPUT_CSV): | $(SCRIPT_R_INPUT) dirs
	SESSAO=$(SESSAO) DIR_SESSAO=$(DIR_SESSAO) $(RSCRIPT) $(SCRIPT_R_INPUT)
input: $(INPUT_CSV)

$(OUTPUT_CSV): | $(TARGET) $(SEQ) $(INPUT_CSV)
	SESSAO=$(SESSAO) COMANDO="$(COMANDO)" bash $(SCRIPT_SHELL) $(INPUT_CSV) $(OUTPUT_CSV)
run: $(OUTPUT_CSV)
	@echo "Sessao $(SESSAO) medida em $$(sed -n 's/^DATA=//p' $(DIR_SESSAO)/ambiente.txt): $(OUTPUT_CSV) (refazer: make rerun SESSAO=$(SESSAO))"

rerun:
	@if [ -f $(OUTPUT_CSV) ]; then mv $(OUTPUT_CSV) $(OUTPUT_CSV).anterior; echo "Anterior salvo em $(OUTPUT_CSV).anterior"; fi
	$(MAKE) $(OUTPUT_CSV)

# Sessoes espacadas: make sessoes INTERVALO_EM_MINUTOS=40 NUMERO_DE_SESSOES=3
sessoes:
	INTERVALO_EM_MINUTOS=$(INTERVALO_EM_MINUTOS) NUMERO_DE_SESSOES=$(NUMERO_DE_SESSOES) COMANDO="$(COMANDO)" bash scripts/mede_sessoes.sh

# Pontos de uma execucao pequena, para os graficos (nao entra na analise de tempo)
PONTOS_CSV = dados/pontos.csv
$(PONTOS_CSV): | $(TARGET)
	./$(TARGET) 10000 4 1 2026 $(PONTOS_CSV) > /dev/null
pontos: $(PONTOS_CSV)

# Relatorio e slides leem figuras e numeros gerados pelo caderno.
docs/figuras/numeros.tex: $(RMD_FILE) $(wildcard dados/*/S*/output_resultados.csv)
	$(MAKE) analise
relatorio: docs/relatorio/relatorio.tex docs/relatorio/acmart.cls docs/figuras/numeros.tex
slides: docs/figuras/numeros.tex docs/slides/slides.tex docs/slides/beamerthemeINF.sty docs/slides/logos/inf-logo-fundo-claro.pdf docs/slides/logos/inf-logo-fundo-escuro.pdf

relatorio slides:
	cd docs/$@ && $(LATEXMK) $(LATEXFLAGS) $@.tex
	cp docs/$@/.build/$@.pdf docs/$@/$@.pdf
	@echo "Gerado: docs/$@/$@.pdf"

analise: $(RMD_FILE)
	@ls dados/$(PRINCIPAL)/S*/output_resultados.csv > /dev/null 2>&1 || { echo "Sem dados em dados/$(PRINCIPAL)/: make run SESSAO=1"; exit 1; }
	rm -rf docs/figuras && mkdir -p docs/figuras
	PRINCIPAL=$(PRINCIPAL) $(RSCRIPT) -e "rmarkdown::render('$(RMD_FILE)', output_dir = 'docs')"

clean:
	rm -rf bin/ docs/figuras/ analise_cache/ docs/relatorio/.build/ docs/slides/.build/
	rm -f docs/relatorio/relatorio.pdf docs/slides/slides.pdf docs/analise.html

# Apaga tambem as medicoes.
distclean: clean
	rm -rf dados/

# Manifesto SHA-256, um hash por arquivo: codigo de coleta e dados de todas as sessoes.
CODIGO_COLETA = src/monte_carlo.cpp scripts/gera_layout.R scripts/executor.sh
SESSOES_MEDIDAS = $(sort $(dir $(wildcard dados/*/S*/output_resultados.csv)))
ARQUIVOS_SESSAO = input_experimentos.csv output_resultados.csv ambiente.txt lscpu.txt
ARQUIVOS_HASH = $(CODIGO_COLETA) $(foreach d,$(SESSOES_MEDIDAS),$(addprefix $(d),$(ARQUIVOS_SESSAO))) $(wildcard dados/pontos.csv)
MANIFESTO = dados/SHA256SUMS

# Se ja existe manifesto, so regera se os arquivos que ele cobre nao mudaram.
hashes:
	@test -n "$(SESSOES_MEDIDAS)" || { echo "Nenhuma sessao medida em dados/."; exit 1; }
	@if test -f $(MANIFESTO); then sha256sum --quiet -c $(MANIFESTO) || exit 1; fi
	@set -e; tmp=$$(mktemp dados/SHA256SUMS.XXXXXX); sha256sum $(ARQUIVOS_HASH) > "$$tmp"; mv "$$tmp" $(MANIFESTO)
	@echo "$(MANIFESTO): $$(wc -l < $(MANIFESTO)) arquivos; SHA-256 do manifesto: $$(sha256sum $(MANIFESTO) | cut -c1-16)"

verificar-dados:
	@test -f $(MANIFESTO) || { echo "Falta $(MANIFESTO): make hashes"; exit 1; }
	@sha256sum --quiet -c $(MANIFESTO)
	@sha256sum $(ARQUIVOS_HASH) | cmp -s - $(MANIFESTO) || { echo "O manifesto nao cobre os arquivos atuais: make hashes"; exit 1; }
	@echo "Dados e codigo de coleta conferem com $(MANIFESTO)."

# O que foi medido, sessao a sessao (mesmo plano e mesmo codigo: comparaveis).
resumo:
	@bash scripts/resumo_dados.sh

# Manifesto e commit dos dados, so se houver algo novo; a mensagem e o resumo das sessoes.
versiona-dados: hashes
	@git add dados
	@git diff --cached --quiet -- dados || { { echo "Dados medidos e manifesto SHA-256"; echo; \
	  bash scripts/resumo_dados.sh; echo; echo "SHA-256 de $(MANIFESTO): $$(sha256sum $(MANIFESTO) | cut -d' ' -f1)"; } \
	  | git commit -q -F - && git log -1 --format=%B; }

# Tarball de entrega: clone raso do git (so o ultimo commit) mais o que e gerado
# (PDFs, caderno renderizado e figuras).
GERADOS = $(wildcard docs/relatorio/relatorio.pdf docs/slides/slides.pdf docs/analise.html docs/figuras/*)

tgz compress: tarball
# Faz tudo: versiona dados novos, gera caderno, relatorio e slides, confere e empacota.
tarball: versiona-dados all verificar-dados
	@test -z "$$(git status --porcelain)" || echo "Aviso: ha arquivos nao commitados (ex.: dados); o tarball leva so o ultimo commit."
	rm -rf .tarball && git clone -q --depth 1 file://$(CURDIR) .tarball/$(PASTA)
	git -C .tarball/$(PASTA) remote remove origin
	@cmp -s $(MANIFESTO) .tarball/$(PASTA)/$(MANIFESTO) && (cd .tarball/$(PASTA) && sha256sum --quiet -c $(MANIFESTO)) || \
	  { rm -rf .tarball; echo "Entrega interrompida: dados e $(MANIFESTO) precisam estar no ultimo commit."; exit 1; }
	$(if $(GERADOS),tar -cf - $(GERADOS) | tar -xf - -C .tarball/$(PASTA))
	tar -czf $(TGZ) -C .tarball $(PASTA) && rm -rf .tarball
	@echo "Gerado: $(TGZ) ($$(du -h $(TGZ) | cut -f1))"
