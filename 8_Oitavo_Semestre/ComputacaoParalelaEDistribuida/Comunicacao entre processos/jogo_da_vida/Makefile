CC     = clang
MPICC  = mpicc
# o mpicc do Ubuntu usa gcc por padrão; força o MESMO compilador da versão
# serial, senão o speedup mede diferença de compilador e não paralelismo
export OMPI_CC = $(CC)
# _POSIX_C_SOURCE: no Linux (glibc), -std=c11 esconde getopt e clock_gettime
CFLAGS = -O3 -std=c11 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Wpedantic

# parâmetros padrão de execução, os mesmos do benchmark (serial ≈ 55 s)
# sobrescreva para testes rápidos: make run-mpi NP=8 N=2048 G=200
NP ?= 4
N  ?= 16384
G  ?= 800

all: build/life_serial build/life_mpi

build:
	mkdir -p build

build/life_serial: life_serial.c life_common.h | build
	$(CC) $(CFLAGS) $< -o $@ -lm

build/life_mpi: life_mpi.c life_common.h | build
	$(MPICC) $(CFLAGS) $< -o $@ -lm

run-serial: build/life_serial
	./build/life_serial -n $(N) -g $(G)

run-mpi: build/life_mpi
	mpirun -np $(NP) ./build/life_mpi -n $(N) -g $(G)

# compara o hash da versão serial com o da MPI para vários nº de processos
check: all
	@./scripts/check.sh

# mede tempos e gera resultados/speedup.csv
bench: all
	./scripts/benchmark.sh

# animação colorida por processo (resultados/animacao.gif)
gif: build/life_mpi
	./scripts/animacao.sh $(NP)

clean:
	rm -rf build

.PHONY: all run-serial run-mpi check bench gif clean
