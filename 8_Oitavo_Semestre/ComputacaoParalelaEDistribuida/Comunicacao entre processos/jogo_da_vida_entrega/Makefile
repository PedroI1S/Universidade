CC     = cc
MPICC  = mpicc
export OMPI_CC = $(CC)
CFLAGS = -O3 -std=c11 -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Wpedantic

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

check: all
	@ref=$$(./build/life_serial -n 1000 -g 200 | grep '^RESULT' | cut -d, -f10); \
	echo "serial     hash=$$ref"; \
	for np in 1 2 3 4 5 6 7 8; do \
	    h=$$(mpirun --oversubscribe -np $$np ./build/life_mpi -n 1000 -g 200 | grep '^RESULT' | cut -d, -f10); \
	    if [ "$$h" = "$$ref" ]; then echo "mpi np=$$np  hash=$$h  OK"; \
	    else echo "mpi np=$$np  hash=$$h  DIFERENTE"; exit 1; fi; \
	done

clean:
	rm -rf build

.PHONY: all run-serial run-mpi check clean
