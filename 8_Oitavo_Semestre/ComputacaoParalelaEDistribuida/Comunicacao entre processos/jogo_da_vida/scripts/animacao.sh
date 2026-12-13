#!/usr/bin/env bash
# Gera resultados/animacao.gif: cada faixa colorida = um processo MPI.
# Padrão: a mesma grade do benchmark (16384 x 16384, 800 gerações, semente 42,
# 30% vivas).
#   painel esquerdo: grade inteira, faixa de cada rank (brilho = fração de vivas)
#   painel direito:  zoom 1:1 de 128 x 128 células na fronteira entre dois ranks
#   legendas desenhadas por scripts/legendas.py (contador de gerações etc.)
# uso: ./scripts/animacao.sh [nº de processos] [lado] [gerações] [quadro a cada k gerações] [quadros/s]
set -euo pipefail
cd "$(dirname "$0")/.."

NP=${1:-4}
N=${2:-16384}
G=${3:-800}
E=${4:-4}
FPS=${5:-10}
FR=$(mktemp -d)
trap 'rm -rf "$FR"' EXIT
mkdir -p resultados

mpirun --oversubscribe -np "$NP" ./build/life_mpi -n "$N" -g "$G" -o "$FR" -e "$E" | grep -v '^RESULT'

PAL="split[x][y];[x]palettegen=max_colors=96[p];[y][p]paletteuse"
# quadros numerados pela geração (0, 4, 8, ...): glob em vez de sequência
if compgen -G "$FR/zoom_*.ppm" > /dev/null; then
    Z=$(( N < 128 ? N : 128 ))
    python3 -I scripts/legendas.py "$FR" "$N" "$NP" "$Z" "$E"
    # layout (igual ao de legendas.py): 2 painéis de 512 px, 16 px entre eles,
    # 60 px de título em cima e 40 px de rodapé
    ffmpeg -loglevel error -y \
        -framerate "$FPS" -pattern_type glob -i "$FR/frame_*.ppm" \
        -framerate "$FPS" -pattern_type glob -i "$FR/zoom_*.ppm" \
        -i "$FR/sobreposicao.png" \
        -framerate "$FPS" -pattern_type glob -i "$FR/rotulo_*.png" \
        -filter_complex "\
[0]scale=128:128:flags=area,scale=512:512:flags=neighbor,pad=1040:612:0:60:color=0x0b0d12[a];\
[1]scale=512:512:flags=neighbor[z];\
[a][z]overlay=528:60[b];\
[b][2]overlay=0:0[c];\
[c][3]overlay=0:580,fps=$FPS,$PAL" \
        resultados/animacao.gif
else
    ffmpeg -loglevel error -y -framerate "$FPS" -pattern_type glob -i "$FR/frame_*.ppm" \
        -vf "scale=512:512:flags=neighbor,$PAL" resultados/animacao.gif
fi
echo "resultados/animacao.gif gerado ($NP processos, ${N}x${N}, $G gerações, 1 quadro a cada $E, $FPS quadros/s)"
