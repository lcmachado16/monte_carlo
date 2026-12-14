# Plano de experimentos de uma sessao: fatorial completo em ordem aleatoria, uma
# semente distinta por execucao. SESSAO=k: outra ordem e outras sementes, em DIR_SESSAO.
options(scipen = 999)          # evita 1e+09 no CSV (stoll() do C++)

SESSAO <- as.integer(Sys.getenv("SESSAO", "1"))
SEED_DOE <- 20260809
n_pontos <- 10^(4:8)
n_threads <- c(1, 2, 3, 4, 5, 6, 8, 12)   # 1 a 6 nucleos fisicos; 8 e 12 com SMT
k_repeticoes <- 1:10

set.seed(SEED_DOE + SESSAO)
paralela <- expand.grid(Repeticao = k_repeticoes, Threads = n_threads, N = n_pontos)
paralela$Versao <- "omp"
sequencial <- expand.grid(Repeticao = k_repeticoes, Threads = 1, N = n_pontos)
sequencial$Versao <- "seq"
design <- rbind(paralela, sequencial)
design <- design[sample(nrow(design)), ]
# Sementes sem reposicao, na faixa [k * 10^9, (k + 1) * 10^9) da sessao k
design$Semente <- SESSAO * 1e9 + sample.int(1e9 - 1, nrow(design))
design$Ordem <- seq_len(nrow(design))
design <- design[, c("Ordem", "Versao", "Repeticao", "Threads", "N", "Semente")]

saida <- file.path(Sys.getenv("DIR_SESSAO", sprintf("dados/S%d", SESSAO)), "input_experimentos.csv")
dir.create(dirname(saida), recursive = TRUE, showWarnings = FALSE)
write.csv(design, saida, row.names = FALSE, quote = FALSE)
cat(sprintf("Sessao %d: %d execucoes -> %s\n", SESSAO, nrow(design), saida))
