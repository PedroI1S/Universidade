#ifndef LIFE_COMMON_H
#define LIFE_COMMON_H

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef unsigned char cell;

typedef struct {
    int n;
    int gens;
    unsigned seed;
    int density;
    const char *dir;
    int every;
} params_t;

static void usage(const char *prog) {
    fprintf(stderr,
            "uso: %s [-n lado] [-g geracoes] [-s semente] [-d densidade%%]\n"
            "          [-o pasta_quadros] [-e a_cada_k_geracoes]\n"
            "padrão: -n 2048 -g 500 -s 42 -d 30\n", prog);
}

static int parse_args(int argc, char **argv, params_t *p) {
    p->n = 2048; p->gens = 500; p->seed = 42; p->density = 30;
    p->dir = NULL; p->every = 1;
    int c;
    while ((c = getopt(argc, argv, "n:g:s:d:o:e:h")) != -1) {
        switch (c) {
        case 'n': p->n = atoi(optarg); break;
        case 'g': p->gens = atoi(optarg); break;
        case 's': p->seed = (unsigned)strtoul(optarg, NULL, 10); break;
        case 'd': p->density = atoi(optarg); break;
        case 'o': p->dir = optarg; break;
        case 'e': p->every = atoi(optarg); break;
        default: return -1;
        }
    }
    if (p->n < 1 || p->gens < 0 || p->every < 1 || p->density < 0 || p->density > 100)
        return -1;
    return 0;
}

static inline int rows_of(int rank, int nprocs, int n) {
    return n / nprocs + (rank < n % nprocs ? 1 : 0);
}

static inline int start_of(int rank, int nprocs, int n) {
    int base = n / nprocs, rem = n % nprocs;
    return rank * base + (rank < rem ? rank : rem);
}

static inline int owner_of(int row, int nprocs, int n) {
    int r = 0;
    while (r + 1 < nprocs && start_of(r + 1, nprocs, n) <= row) r++;
    return r;
}

static inline int initial_cell(int i, int j, unsigned seed, int density) {
    uint64_t x = ((uint64_t)(unsigned)i << 32) ^ (uint64_t)(unsigned)j ^
                 ((uint64_t)seed * 0x9E3779B97F4A7C15ULL);
    x ^= x >> 33; x *= 0xff51afd7ed558ccdULL;
    x ^= x >> 33; x *= 0xc4ceb9fe1a85ec53ULL;
    x ^= x >> 33;
    return (int)(x % 100) < density;
}

static void init_grid(cell *g, int n, unsigned seed, int density) {
    int w = n + 2;
    memset(g, 0, (size_t)(n + 2) * w);
    for (int i = 0; i < n; i++)
        for (int j = 0; j < n; j++)
            g[(size_t)(i + 1) * w + (j + 1)] = (cell)initial_cell(i, j, seed, density);
}

static void step(const cell *restrict cur, cell *restrict next, int rows, int n) {
    int w = n + 2;
    for (int i = 1; i <= rows; i++) {
        const cell *up = cur + (size_t)(i - 1) * w;
        const cell *mid = cur + (size_t)i * w;
        const cell *dn = cur + (size_t)(i + 1) * w;
        cell *out = next + (size_t)i * w;
        for (int j = 1; j <= n; j++) {
            int viz = up[j - 1] + up[j] + up[j + 1] +
                      mid[j - 1]          + mid[j + 1] +
                      dn[j - 1] + dn[j] + dn[j + 1];
            out[j] = (cell)((viz == 3) | ((viz == 2) & mid[j]));
        }
    }
}

static void checksum(const cell *g, int n, long *alive, uint64_t *hash) {
    int w = n + 2;
    uint64_t h = 1469598103934665603ULL;
    long a = 0;
    for (int i = 1; i <= n; i++)
        for (int j = 1; j <= n; j++) {
            cell c = g[(size_t)i * w + j];
            a += c;
            h = (h ^ c) * 1099511628211ULL;
        }
    *alive = a;
    *hash = h;
}

static void write_frame(const char *dir, int gen, const cell *g, int n, int nprocs) {
    static const unsigned char pal[8][3] = {
        {0x4c, 0xc9, 0xf0}, {0xf7, 0x25, 0x85}, {0x80, 0xed, 0x99}, {0xff, 0xb7, 0x03},
        {0xb5, 0x17, 0x9e}, {0x43, 0x61, 0xee}, {0xfb, 0x56, 0x07}, {0x06, 0xd6, 0xa0}};
    int scale = (n + 511) / 512;
    int side = (n + scale - 1) / scale;
    int w = n + 2;
    char path[1024];
    snprintf(path, sizeof path, "%s/frame_%05d.ppm", dir, gen);
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); return; }
    fprintf(f, "P6\n%d %d\n255\n", side, side);
    unsigned char *line = malloc((size_t)side * 3);
    for (int bi = 0; bi < side; bi++) {
        int row0 = bi * scale;
        const unsigned char *c = pal[owner_of(row0, nprocs, n) % 8];
        for (int bj = 0; bj < side; bj++) {
            int vivas = 0, total = 0;
            for (int di = 0; di < scale && row0 + di < n; di++)
                for (int dj = 0; dj < scale && bj * scale + dj < n; dj++) {
                    vivas += g[(size_t)(row0 + di + 1) * w + bj * scale + dj + 1];
                    total++;
                }
            double a = total ? (double)vivas / total : 0.0;
            if (scale > 1) { a = sqrt(a / 0.35); if (a > 1.0) a = 1.0; }
            for (int k = 0; k < 3; k++) {
                int fundo = c[k] / 9 + 8;
                line[bj * 3 + k] = (unsigned char)(fundo + a * (c[k] - fundo) + 0.5);
            }
        }
        fwrite(line, 3, (size_t)side, f);
    }
    free(line);
    fclose(f);

    if (scale == 1) return;
    int z = n < 128 ? n : 128;
    int fr = nprocs > 1 ? start_of(nprocs / 2, nprocs, n) : n / 2;
    int i0 = fr - z / 2, j0 = n / 2 - z / 2;
    if (i0 < 0) i0 = 0;
    if (i0 + z > n) i0 = n - z;
    snprintf(path, sizeof path, "%s/zoom_%05d.ppm", dir, gen);
    f = fopen(path, "wb");
    if (!f) { perror(path); return; }
    fprintf(f, "P6\n%d %d\n255\n", z, z);
    for (int i = i0; i < i0 + z; i++) {
        const unsigned char *c = pal[owner_of(i, nprocs, n) % 8];
        for (int j = j0; j < j0 + z; j++) {
            int viva = g[(size_t)(i + 1) * w + j + 1];
            unsigned char px[3];
            for (int k = 0; k < 3; k++) px[k] = viva ? c[k] : (unsigned char)(c[k] / 9 + 8);
            fwrite(px, 1, 3, f);
        }
    }
    fclose(f);
}

#endif
