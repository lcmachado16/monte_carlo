# Projeto experimental (DOE) da etapa 03: fatorial completo (Versao/Threads) x N x
# Repeticao, execucao em ordem ALEATORIA (controla deriva temporal) e uma semente
# distinta por execucao (registrada no CSV e repassada ao C++).
# Uma sessao e uma bateria completa do plano. SESSAO=k gera outra ordem e outras
# sementes e grava em dados/S<k>/: rodar sessoes em momentos diferentes da
# replicacao de verdade (rodadas seguidas na mesma hora sao pseudo-replicas).
options(scipen = 999)          # evita 1e+09 no CSV (stoll() do C++)

SESSAO <- as.integer(Sys.getenv("SESSAO", "1"))
SEED_DOE <- 20260809           # semente do proprio projeto (muda => outro plano)
n_pontos <- 10^(4:8)           # 10^9 saiu: 46 s com 1 thread na etapa 02
n_threads <- c(1, 2, 3, 4, 5, 6, 8, 12)   # 1 a 6 nucleos fisicos; 8 e 12 com SMT
k_repeticoes <- 1:10

set.seed(SEED_DOE + SESSAO)
paralela <- expand.grid(Repeticao = k_repeticoes, Threads = n_threads, N = n_pontos)
paralela$Versao <- "omp"
sequencial <- expand.grid(Repeticao = k_repeticoes, Threads = 1, N = n_pontos)
sequencial$Versao <- "seq"     # versao sem OpenMP: so com 1 thread
design <- rbind(paralela, sequencial)
design <- design[sample(nrow(design)), ]                  # ordem aleatoria
# Sementes unicas na sessao (sem reposicao) e distintas entre sessoes:
# a sessao k usa a faixa [k * 10^9, (k + 1) * 10^9).
design$Semente <- SESSAO * 1e9 + sample.int(1e9 - 1, nrow(design))
design$Ordem <- seq_len(nrow(design))
design <- design[, c("Ordem", "Versao", "Repeticao", "Threads", "N", "Semente")]

saida <- sprintf("dados/S%d/input_experimentos.csv", SESSAO)
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
write.csv(design, saida, row.names = FALSE, quote = FALSE)
cat(sprintf("Sessao %d: %d execucoes -> %s\n", SESSAO, nrow(design), saida))
