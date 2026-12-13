// Monte Carlo para estimar pi.
// O mesmo fonte gera as duas versoes: com -fopenmp, a paralela (bin/monte_carlo);
// sem -fopenmp, a sequencial pura (bin/monte_carlo_seq), que so aceita Threads = 1.
// Uso: ./monte_carlo <N> <Threads> <Repeticao> [Semente=12345] [arquivo_pontos.csv]
// Saida CSV: Repeticao,Threads,N,M,Pi_Estimado,Erro_Abs,Erro_Rel_Perc,Tempo_Execucao,Semente,Threads_Reais
// Com arquivo_pontos.csv (N <= 10^6), grava cada ponto sorteado: Thread,Indice,X,Y,Dentro.
// Guardar os pontos custa tempo: execucoes com esse arquivo nao entram na analise de tempo.
#include <iostream>
#include <fstream>
#include <vector>
#include <iomanip>
#include <string>
#include <random>
#include <cmath>
#include <cstdint>
#include <chrono>
#ifdef _OPENMP
#include <omp.h>
#else
// Versao sequencial: sem OpenMP, os #pragma omp sao ignorados e estas funcoes
// fazem o papel da biblioteca com uma unica thread (a de numero 0).
inline void omp_set_num_threads(int) {}
inline int omp_get_num_threads() { return 1; }
inline int omp_get_thread_num() { return 0; }
#endif
using namespace std;

int main(int argc, char* argv[]) {
    if (argc < 4 || argc > 6) {
        cerr << "Uso: ./monte_carlo <N> <Threads> <Repeticao> [Semente] [arquivo_pontos.csv]" << endl;
        return 1;
    }
    long long N = stoll(argv[1]);
    int num_threads = stoi(argv[2]);
    long long repeticao = stoll(argv[3]);
    unsigned long long semente = (argc >= 5) ? stoull(argv[4]) : 12345ULL;
#ifndef _OPENMP
    if (num_threads != 1) {
        cerr << "Erro: a versao sequencial so aceita Threads = 1" << endl;
        return 1;
    }
#endif
    string arq_pontos = (argc == 6) ? argv[5] : "";
    bool grava = !arq_pontos.empty();
    if (grava && N > 1000000) {
        cerr << "Erro: para gravar os pontos, use N <= 1000000" << endl;
        return 1;
    }
    // Pontos sorteados por cada thread (so com arquivo de pontos)
    struct Ponto { long long i; double x, y; };
    vector<vector<Ponto>> pontos(grava ? num_threads : 0);

    long long M = 0;
    int threads_reais = 0;
    const double pi_ref = acos(-1.0); // Ground truth: pi = 3.14159265358979323846
    omp_set_num_threads(num_threads);

    // Relogio monotonico, o mesmo nas duas versoes (omp_get_wtime so existe com OpenMP)
    auto t0 = chrono::steady_clock::now();
    #pragma omp parallel reduction(+:M)
    {
        #pragma omp single
        threads_reais = omp_get_num_threads();

        // Fluxo independente por (semente da execucao, thread): seed_seq mistura os
        // valores, evitando que threads/repeticoes diferentes compartilhem sequencias
        // (o esquema "12345 + tid + rep" repetia fluxos entre repeticoes).
        int tid = omp_get_thread_num();
        seed_seq ss{(uint32_t)(semente & 0xFFFFFFFFu), (uint32_t)(semente >> 32),
                    (uint32_t)tid};
        mt19937 rng(ss);
        uniform_real_distribution<double> dist(-1.0, 1.0);

        #pragma omp for schedule(static)   // explicito: M depende do particionamento
        for (long long i = 0; i < N; ++i) {
            double x = dist(rng), y = dist(rng);
            if (x * x + y * y <= 1.0) M++;
            if (grava) pontos[tid].push_back({i, x, y});
        }
    }
    double tempo = chrono::duration<double>(chrono::steady_clock::now() - t0).count();

    if (grava) {   // fora do tempo medido
        ofstream f(arq_pontos);
        f << "Thread,Indice,X,Y,Dentro\n" << setprecision(10);
        for (size_t t = 0; t < pontos.size(); ++t)
            for (const Ponto& q : pontos[t])
                f << t << "," << q.i << "," << q.x << "," << q.y << ","
                  << (q.x * q.x + q.y * q.y <= 1.0) << "\n";
    }

    double pi_est = 4.0 * (double)M / (double)N;
    double erro_abs = fabs(pi_est - pi_ref);
    cout << setprecision(10)
         << repeticao << "," << num_threads << "," << N << "," << M << ","
         << pi_est << "," << erro_abs << "," << (erro_abs / pi_ref) * 100.0 << ","
         << tempo << "," << semente << "," << threads_reais << endl;
    return 0;
}
