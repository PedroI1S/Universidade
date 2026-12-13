/*
 * life_serial.c - Jogo da Vida de Conway, versão serial (referência).
 *
 * Compilar:  make
 * Executar:  ./build/life_serial -n 2048 -g 500
 */
#include <time.h>
#include "life_common.h"

static double now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec * 1e-9;
}

int main(int argc, char **argv) {
    params_t p;
    if (parse_args(argc, argv, &p) != 0) { usage(argv[0]); return 1; }

    int n = p.n;
    size_t bytes = (size_t)(n + 2) * (n + 2);
    cell *cur = malloc(bytes), *next = calloc(bytes, 1);
    if (!cur || !next) { fprintf(stderr, "sem memória\n"); return 1; }

    init_grid(cur, n, p.seed, p.density);

    double t0 = now();
    for (int g = 0; g < p.gens; g++) {
        if (p.dir && g % p.every == 0) write_frame(p.dir, g, cur, n, 1);
        step(cur, next, n, n);
        cell *tmp = cur; cur = next; next = tmp;
    }
    double t1 = now();
    if (p.dir) write_frame(p.dir, p.gens, cur, n, 1);

    long alive; uint64_t hash;
    checksum(cur, n, &alive, &hash);

    printf("Serial | N=%d geracoes=%d | tempo=%.4f s | vivas=%ld | hash=%016llx\n",
           n, p.gens, t1 - t0, alive, (unsigned long long)hash);
    /* linha fácil de processar pelo script de benchmark */
    printf("RESULT,serial,1,%d,%d,%.6f,%.6f,0,%ld,%016llx\n",
           n, p.gens, t1 - t0, t1 - t0, alive, (unsigned long long)hash);

    free(cur); free(next);
    return 0;
}
