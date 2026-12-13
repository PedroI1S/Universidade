#!/usr/bin/env bash
# Copia o código para ~/jogo_da_vida em cada VM Lima e compila.
# O MPI exige o executável no MESMO caminho em todos os nós.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="$PWD"

for n in no1 no2; do
    limactl shell --workdir / "$n" bash -c "
        mkdir -p ~/jogo_da_vida && cd \"$SRC\" &&
        cp -r Makefile *.c *.h scripts hosts_lima.txt ~/jogo_da_vida/ &&
        cd ~/jogo_da_vida && make -s && echo \"  \$(hostname): compilado em ~/jogo_da_vida\""
done
