#!/bin/bash
# Prepara a VM Metasploitable 2 no macOS (host): baixa o zip e converte o VMDK para qcow2.
# Uso: bash scripts/preparar_metasploitable.sh
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VM_DIR="$BASE_DIR/metasploitable"
ZIP="$VM_DIR/metasploitable-linux-2.0.0.zip"
EXTRACT="$VM_DIR/extracted"
QCOW="$VM_DIR/metasploitable.qcow2"

mkdir -p "$VM_DIR"

if [ -f "$QCOW" ]; then
  echo "OK: $QCOW ja existe"
  exit 0
fi

if [ ! -f "$ZIP" ]; then
  echo "Baixando Metasploitable 2 (~800 MB)..."
  curl -L --fail --retry 3 -o "$ZIP" \
    "https://sourceforge.net/projects/metasploitable/files/Metasploitable2/metasploitable-linux-2.0.0.zip/download"
fi

echo "Extraindo..."
mkdir -p "$EXTRACT"
unzip -o "$ZIP" -d "$EXTRACT" >/dev/null

# Prefere o descritor principal; ignora os extents de um VMDK dividido (-s001, -s002...).
VMDK=$(find "$EXTRACT" -name '*.vmdk' ! -name '*-s[0-9][0-9][0-9].vmdk' | head -1)
if [ -z "$VMDK" ]; then
  VMDK=$(find "$EXTRACT" -name '*.vmdk' | head -1)
fi
if [ -z "$VMDK" ]; then
  echo "ERRO: VMDK nao encontrado dentro do zip."
  exit 1
fi

echo "Convertendo VMDK para qcow2 (isso pode levar alguns minutos)..."
qemu-img convert -f vmdk -O qcow2 "$VMDK" "$QCOW"
echo "OK: $QCOW"
ls -lh "$QCOW"
