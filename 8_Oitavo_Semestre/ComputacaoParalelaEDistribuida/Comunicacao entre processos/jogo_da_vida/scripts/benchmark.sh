#!/usr/bin/env bash
# Mede o tempo da versão serial e da versão MPI com vários nº de processos.
#
# Variáveis (opcionais):
#   N=16384 G=800 REPS=3 PROCS="1 2 4 6 8 10"  ./scripts/benchmark.sh
#   (padrão 16384 x 800: a versão serial leva ≈ 55 s, o enunciado pede ≥ 50 s)
#   HOSTFILE=hosts.txt  PROCS="2 4 8 16"      ./scripts/benchmark.sh   (2 nós)
#   EXTRA="--mca btl_tcp_if_include en0"                              (flags extras do mpirun)
#   NOS=2  divide os ranks em blocos iguais por nó (np/2 em cada máquina), assim
#          até np=2 usa as duas máquinas e só uma fronteira cruza a rede
#
# Saídas:
#   resultados/bruto.csv     todas as execuções
#   resultados/speedup.csv   mediana por nº de processos (vai para a planilha .ods)
set -euo pipefail
cd "$(dirname "$0")/.."

N=${N:-16384}
G=${G:-800}
REPS=${REPS:-3}
PROCS=${PROCS:-"1 2 4 6 8 10"}
OUT=${OUT:-resultados}
MPIRUN_ARGS="--oversubscribe ${EXTRA:-}"
[[ -n "${HOSTFILE:-}" ]] && MPIRUN_ARGS="$MPIRUN_ARGS --hostfile $HOSTFILE"

mkdir -p "$OUT"
RAW="$OUT/bruto.csv"
echo "versao,processos,n,geracoes,tempo_total,tempo_laco,tempo_halo,vivas,hash" > "$RAW"

echo "== N=$N, $G gerações, $REPS repetições =="
for r in $(seq "$REPS"); do
    line=$(./build/life_serial -n "$N" -g "$G" | grep '^RESULT' | cut -d, -f2-)
    echo "$line" >> "$RAW"
    echo "serial         rep $r: $(echo "$line" | cut -d, -f5) s"
done

for np in $PROCS; do
    MAP=""
    [[ -n "${NOS:-}" ]] && MAP="--map-by ppr:$((np / NOS)):node"
    for r in $(seq "$REPS"); do
        line=$(mpirun $MPIRUN_ARGS $MAP -np "$np" ./build/life_mpi -n "$N" -g "$G" | grep '^RESULT' | cut -d, -f2-)
        echo "$line" >> "$RAW"
        echo "mpi np=$(printf '%-3d' "$np")     rep $r: $(echo "$line" | cut -d, -f5) s"
    done
done

python3 scripts/analisa.py "$RAW" "$OUT"
