/*
 * life_mpi.c - Jogo da Vida de Conway, versão paralela com MPI.
 *
 * Decomposição: a grade N x N é dividida em FAIXAS HORIZONTAIS de linhas,
 * uma por processo (N/P linhas cada; os primeiros N%P ganham uma a mais).
 *
 *        +----------------------+
 *        |  rank 0  (linhas  0..)|   cada processo guarda sua faixa
 *        +----------------------+   + 1 linha fantasma acima
 *        |  rank 1              |   + 1 linha fantasma abaixo
 *        +----------------------+
 *        |  rank 2              |   as linhas fantasma são cópias das
 *        +----------------------+   bordas dos vizinhos, trocadas a
 *        |  rank 3              |   cada geração com MPI_Send/MPI_Recv
 *        +----------------------+
 *
 * Comunicação (somente ponto a ponto, MPI_Send / MPI_Recv):
 *   1. Distribuição: o rank 0 gera a grade inteira e envia a faixa de cada
 *      processo (um "scatter" feito à mão).
 *   2. A cada geração: troca de bordas (halo) com os vizinhos de cima e de
 *      baixo. Para evitar deadlock, processos PARES enviam primeiro e
 *      recebem depois; processos ÍMPARES fazem o contrário.
 *   3. Coleta: cada processo envia sua faixa final ao rank 0 (um "gather"
 *      feito à mão), que verifica o resultado contra a versão serial.
 *
 * Compilar:  make
 * Executar:  mpirun -np 4 ./build/life_mpi -n 2048 -g 500
 */
#include <mpi.h>
#include "life_common.h"

enum { TAG_INIT = 1, TAG_PARA_CIMA = 2, TAG_PARA_BAIXO = 3, TAG_COLETA = 4, TAG_TEMPOS = 5, TAG_HOST = 6 };

/* Cada processo envia o nome da sua máquina ao rank 0, que imprime o mapa
   rank -> máquina -> faixa de linhas. Mostra onde cada fronteira de faixa
   cruza a rede quando rodamos em mais de um nó. */
static void mostra_mapa(int rank, int nprocs, int n) {
    char nome[MPI_MAX_PROCESSOR_NAME] = {0};
    int len;
    MPI_Get_processor_name(nome, &len);
    if (rank != 0) {
        MPI_Send(nome, MPI_MAX_PROCESSOR_NAME, MPI_CHAR, 0, TAG_HOST, MPI_COMM_WORLD);
        return;
    }
    char anterior[MPI_MAX_PROCESSOR_NAME];
    for (int r = 0; r < nprocs; r++) {
        char host[MPI_MAX_PROCESSOR_NAME];
        if (r == 0) memcpy(host, nome, sizeof host);
        else MPI_Recv(host, MPI_MAX_PROCESSOR_NAME, MPI_CHAR, r, TAG_HOST, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        int ini = start_of(r, nprocs, n);
        if (r > 0 && strcmp(host, anterior) != 0)
            printf("      ~~~~~~~~ fronteira %d|%d atravessa a rede ~~~~~~~~\n", r - 1, r);
        printf("  rank %-3d em %-22s linhas %6d..%-6d\n", r, host, ini, ini + rows_of(r, nprocs, n) - 1);
        memcpy(anterior, host, sizeof anterior);
    }
    fflush(stdout);
}

/* ---------------------------------------------------------------------- */
/* Troca de bordas com os vizinhos.                                        */
/*   - minha 1a linha real (1)       vai para o vizinho de cima  (rank-1), */
/*     que a guarda na linha fantasma de baixo dele;                       */
/*   - minha última linha real (rows) vai para o vizinho de baixo (rank+1), */
/*     que a guarda na linha fantasma de cima dele (linha 0).              */
/* Ordem par/ímpar: enquanto um par faz Send, o ímpar ao lado está em Recv, */
/* então nunca há dois processos vizinhos bloqueados em Send ao mesmo tempo. */
/* ---------------------------------------------------------------------- */
static void troca_bordas(cell *g, int rows, int n, int rank, int nprocs) {
    int w = n + 2;
    int cima = rank - 1, baixo = rank + 1;
    cell *primeira_real = g + (size_t)1 * w;
    cell *ultima_real = g + (size_t)rows * w;
    cell *fantasma_cima = g;
    cell *fantasma_baixo = g + (size_t)(rows + 1) * w;

    if (rank % 2 == 0) {
        if (cima >= 0)      MPI_Send(primeira_real, w, MPI_UNSIGNED_CHAR, cima, TAG_PARA_CIMA, MPI_COMM_WORLD);
        if (baixo < nprocs) MPI_Send(ultima_real, w, MPI_UNSIGNED_CHAR, baixo, TAG_PARA_BAIXO, MPI_COMM_WORLD);
        if (cima >= 0)      MPI_Recv(fantasma_cima, w, MPI_UNSIGNED_CHAR, cima, TAG_PARA_BAIXO, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        if (baixo < nprocs) MPI_Recv(fantasma_baixo, w, MPI_UNSIGNED_CHAR, baixo, TAG_PARA_CIMA, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
    } else {
        if (cima >= 0)      MPI_Recv(fantasma_cima, w, MPI_UNSIGNED_CHAR, cima, TAG_PARA_BAIXO, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        if (baixo < nprocs) MPI_Recv(fantasma_baixo, w, MPI_UNSIGNED_CHAR, baixo, TAG_PARA_CIMA, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        if (cima >= 0)      MPI_Send(primeira_real, w, MPI_UNSIGNED_CHAR, cima, TAG_PARA_CIMA, MPI_COMM_WORLD);
        if (baixo < nprocs) MPI_Send(ultima_real, w, MPI_UNSIGNED_CHAR, baixo, TAG_PARA_BAIXO, MPI_COMM_WORLD);
    }
}

/* Coleta as faixas de todos os processos na grade completa do rank 0. */
static void coleta(cell *full, cell *local, int rows, int n, int rank, int nprocs) {
    int w = n + 2;
    if (rank == 0) {
        memcpy(full + (size_t)1 * w, local + (size_t)1 * w, (size_t)rows * w);
        for (int r = 1; r < nprocs; r++) {
            int ini = start_of(r, nprocs, n), qtd = rows_of(r, nprocs, n);
            MPI_Recv(full + (size_t)(ini + 1) * w, qtd * w, MPI_UNSIGNED_CHAR, r, TAG_COLETA,
                     MPI_COMM_WORLD, MPI_STATUS_IGNORE);
        }
    } else {
        MPI_Send(local + (size_t)1 * w, rows * w, MPI_UNSIGNED_CHAR, 0, TAG_COLETA, MPI_COMM_WORLD);
    }
}

int main(int argc, char **argv) {
    MPI_Init(&argc, &argv);
    int rank, nprocs;
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &nprocs);

    params_t p;
    if (parse_args(argc, argv, &p) != 0 || p.n < nprocs) {
        if (rank == 0) {
            usage(argv[0]);
            if (p.n < nprocs) fprintf(stderr, "erro: N (%d) precisa ser >= nº de processos (%d)\n", p.n, nprocs);
        }
        MPI_Finalize();
        return 1;
    }

    int n = p.n, w = n + 2;
    int rows = rows_of(rank, nprocs, n);

    /* faixa local: rows linhas reais + 2 fantasmas, todas com moldura lateral */
    cell *cur = calloc((size_t)(rows + 2) * w, 1);
    cell *next = calloc((size_t)(rows + 2) * w, 1);
    cell *full = NULL;                       /* grade completa: só no rank 0 */
    if (rank == 0) full = malloc((size_t)(n + 2) * w);

    if (rank == 0) printf("MPI | %d processos | N=%d geracoes=%d\n", nprocs, n, p.gens);
    mostra_mapa(rank, nprocs, n);

    MPI_Barrier(MPI_COMM_WORLD);
    double t_inicio = MPI_Wtime();

    /* ---- 1. distribuição das faixas (rank 0 -> demais) ---------------- */
    if (rank == 0) {
        init_grid(full, n, p.seed, p.density);
        memcpy(cur + (size_t)1 * w, full + (size_t)1 * w, (size_t)rows * w);
        for (int r = 1; r < nprocs; r++) {
            int ini = start_of(r, nprocs, n), qtd = rows_of(r, nprocs, n);
            MPI_Send(full + (size_t)(ini + 1) * w, qtd * w, MPI_UNSIGNED_CHAR, r, TAG_INIT, MPI_COMM_WORLD);
        }
    } else {
        MPI_Recv(cur + (size_t)1 * w, rows * w, MPI_UNSIGNED_CHAR, 0, TAG_INIT, MPI_COMM_WORLD,
                 MPI_STATUS_IGNORE);
    }

    double t_loop = MPI_Wtime();
    double t_halo = 0.0;   /* tempo gasto só trocando bordas */

    /* ---- 2. gerações -------------------------------------------------- */
    for (int g = 0; g < p.gens; g++) {
        if (p.dir && g % p.every == 0) {          /* quadros: só para a demo */
            coleta(full, cur, rows, n, rank, nprocs);
            if (rank == 0) write_frame(p.dir, g, full, n, nprocs);
        }

        double th = MPI_Wtime();
        troca_bordas(cur, rows, n, rank, nprocs);
        t_halo += MPI_Wtime() - th;

        step(cur, next, rows, n);
        cell *tmp = cur; cur = next; next = tmp;
    }
    double t_fim_loop = MPI_Wtime();

    /* ---- 3. coleta do resultado (demais -> rank 0) -------------------- */
    coleta(full, cur, rows, n, rank, nprocs);
    double t_fim = MPI_Wtime();

    /* tempos de cada processo -> rank 0 (o tempo de um passo paralelo é o
       do processo mais lento, então reportamos o máximo) */
    double meus[3] = {t_fim - t_inicio, t_fim_loop - t_loop, t_halo};
    if (rank == 0) {
        double mx[3] = {meus[0], meus[1], meus[2]};
        for (int r = 1; r < nprocs; r++) {
            double t[3];
            MPI_Recv(t, 3, MPI_DOUBLE, r, TAG_TEMPOS, MPI_COMM_WORLD, MPI_STATUS_IGNORE);
            for (int k = 0; k < 3; k++) if (t[k] > mx[k]) mx[k] = t[k];
        }
        if (p.dir) write_frame(p.dir, p.gens, full, n, nprocs);

        long alive; uint64_t hash;
        checksum(full, n, &alive, &hash);
        printf("MPI | tempo total=%.4f s | laço=%.4f s | troca de bordas=%.4f s | vivas=%ld | hash=%016llx\n",
               mx[0], mx[1], mx[2], alive, (unsigned long long)hash);
        printf("RESULT,mpi,%d,%d,%d,%.6f,%.6f,%.6f,%ld,%016llx\n",
               nprocs, n, p.gens, mx[0], mx[1], mx[2], alive, (unsigned long long)hash);
    } else {
        MPI_Send(meus, 3, MPI_DOUBLE, 0, TAG_TEMPOS, MPI_COMM_WORLD);
    }

    free(cur); free(next); free(full);
    MPI_Finalize();
    return 0;
}
