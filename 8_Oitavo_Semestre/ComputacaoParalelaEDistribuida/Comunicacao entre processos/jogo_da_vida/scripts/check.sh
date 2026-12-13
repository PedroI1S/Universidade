#!/usr/bin/env bash
# Confere se a versão MPI produz exatamente a mesma grade final que a serial,
# para vários números de processos (inclusive divisões não exatas de N).
set -euo pipefail
cd "$(dirname "$0")/.."

N=${N:-1000}
G=${G:-200}
ARGS="-n $N -g $G -s 7"

ref=$(./build/life_serial $ARGS | grep '^RESULT' | cut -d, -f10)
echo "serial: hash=$ref"

ok=1
for np in 1 2 3 4 5 6 7 8; do
    h=$(mpirun --oversubscribe -np "$np" ./build/life_mpi $ARGS | grep '^RESULT' | cut -d, -f10)
    if [[ "$h" == "$ref" ]]; then st="OK"; else st="DIFERENTE"; ok=0; fi
    printf "mpi np=%-2d hash=%s  %s\n" "$np" "$h" "$st"
done

[[ $ok == 1 ]] && echo "Todas as execuções batem com a versão serial." || { echo "ERRO: resultados diferentes"; exit 1; }
