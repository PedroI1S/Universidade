#!/bin/bash
# Inicia a VM Metasploitable 2 no macOS (host) com QEMU (emulacao x86).
# Portas publicadas no host:
#   2222 -> 22    (SSH)
#   8081 -> 80    (DVWA, Mutillidae, phpBB2)
#   8181 -> 8180  (Tomcat Manager)
#   2121 -> 21    (vsftpd)
#   6200 -> 6200  (backdoor do vsftpd 2.3.4)
#   3306 -> 3306  (MySQL; usado para validar credenciais vazadas pelo TikiWiki)
# Uso: bash scripts/iniciar_metasploitable.sh
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VM_DIR="$BASE_DIR/metasploitable"
QCOW="$VM_DIR/metasploitable.qcow2"
PIDFILE="$VM_DIR/qemu.pid"
LOG="$VM_DIR/qemu.log"

if [ ! -f "$QCOW" ]; then
  echo "ERRO: $QCOW nao existe. Rode primeiro: bash scripts/preparar_metasploitable.sh"
  exit 1
fi

if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "Metasploitable ja esta rodando (PID $(cat "$PIDFILE"))."
  exit 0
fi

if ! command -v qemu-system-i386 >/dev/null 2>&1; then
  echo "ERRO: qemu-system-i386 nao encontrado. Instale com: brew install qemu"
  exit 1
fi

echo "Iniciando Metasploitable 2 (emulacao x86; o boot pode levar 1-3 min)..."
rm -f "$VM_DIR/qemu-monitor.sock"
nohup qemu-system-i386 \
  -M pc -m 1024 -smp 1 \
  -drive file="$QCOW",format=qcow2,if=ide \
  -netdev user,id=net0,hostfwd=tcp::2222-:22,hostfwd=tcp::8081-:80,hostfwd=tcp::8181-:8180,hostfwd=tcp::2121-:21,hostfwd=tcp::6200-:6200,hostfwd=tcp::3306-:3306 \
  -device e1000,netdev=net0 \
  -display none -vga std \
  -monitor unix:"$VM_DIR/qemu-monitor.sock",server,nowait \
  -serial file:"$VM_DIR/serial.log" \
  -pidfile "$PIDFILE" \
  > "$LOG" 2>&1 &

echo "QEMU iniciado (PID $!)."
echo "Aguarde o boot e teste: curl -s -o /dev/null -w '%{http_code}\\n' http://127.0.0.1:8081/dvwa/login.php"
