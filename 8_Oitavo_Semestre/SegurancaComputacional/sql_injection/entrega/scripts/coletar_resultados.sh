#!/bin/bash
# Coleta as evidencias dos 3 sites SQLi + exploit vsftpd da VM Metasploitable 2.
# Roda no macOS (host). A VM Metasploitable e a Kali precisam estar no ar.
#
# Uso:
#   bash scripts/coletar_resultados.sh
#
# Saida:
#   evidencias/resumo-metasploitable.txt

set -uo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$BASE_DIR/evidencias/resumo-metasploitable.txt"
VM_DIR="$BASE_DIR/metasploitable"
PIDFILE="$VM_DIR/qemu.pid"

mkdir -p "$BASE_DIR/evidencias"

if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "[+] VM Metasploitable rodando (PID $(cat "$PIDFILE"))."
else
  echo "[!] A VM Metasploitable nao parece estar rodando."
  echo "    Inicie com: bash $BASE_DIR/scripts/iniciar_metasploitable.sh"
  exit 1
fi

echo "[*] Verificando os alvos no host (127.0.0.1:8081)..."
for path in dvwa/login.php mutillidae/index.php tikiwiki/tiki-listpages.php; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "http://127.0.0.1:8081/$path" || echo 000)
  printf '    %-35s HTTP %s\n' "$path" "$code"
done
echo

echo "[*] Coletando resultados na Kali (192.168.5.15 -> 192.168.5.2:8081)..."
{
  echo "======================================================================"
  echo "RESUMO — 3 SITES SQLi + EXPLOIT NA VM METASPLOITABLE 2"
  echo "Data: $(date)"
  echo "Kali: $(limactl shell kali hostname 2>/dev/null) (192.168.5.15)"
  echo "Alvo: Metasploitable 2 (QEMU) — http://192.168.5.2:8081"
  echo "======================================================================"

  echo
  echo "######################################################################"
  echo "# 1/4 — DVWA"
  echo "######################################################################"
  limactl shell kali bash -s dvwa < "$BASE_DIR/scripts/executar_testes_metasploitable.sh"

  echo
  echo "######################################################################"
  echo "# 2/4 — MUTILLIDAE"
  echo "######################################################################"
  limactl shell kali bash -s mutillidae < "$BASE_DIR/scripts/executar_testes_metasploitable.sh"

  echo
  echo "######################################################################"
  echo "# 3/4 — TIKIWIKI"
  echo "######################################################################"
  limactl shell kali bash -s tikiwiki < "$BASE_DIR/scripts/executar_testes_metasploitable.sh"

  echo
  echo "######################################################################"
  echo "# 4/4 — EXPLOIT vsftpd 2.3.4 (Metasploit)"
  echo "######################################################################"
  limactl shell kali bash -s < "$BASE_DIR/scripts/executar_exploit_vsftpd.sh"
} 2>&1 | tee "$OUT"

echo
echo "[+] Evidencia completa: $OUT"
