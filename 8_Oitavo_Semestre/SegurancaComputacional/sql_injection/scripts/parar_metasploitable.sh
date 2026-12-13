#!/bin/bash
# Para a VM Metasploitable 2 iniciada por scripts/iniciar_metasploitable.sh.
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PIDFILE="$BASE_DIR/metasploitable/qemu.pid"

if [ ! -f "$PIDFILE" ]; then
  echo "PID file nao encontrado; a VM provavelmente nao esta rodando."
  exit 0
fi

PID=$(cat "$PIDFILE")
if kill -0 "$PID" 2>/dev/null; then
  kill "$PID"
  echo "Metasploitable parada (PID $PID)."
else
  echo "Processo $PID nao esta ativo."
fi
rm -f "$PIDFILE"
