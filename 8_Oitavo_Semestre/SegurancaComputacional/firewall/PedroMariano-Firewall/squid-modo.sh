#!/bin/bash
set -euo pipefail
base=$(cd -- "$(dirname -- "$0")" && pwd)
case "${1:-}" in
  livre) arquivo="$base/squid-sem-bloqueio.conf" ;;
  bloqueado) arquivo="$base/squid-com-bloqueio.conf" ;;
  *) echo 'Uso: squid-modo.sh livre|bloqueado'; exit 2 ;;
esac
[[ $(id -u) == 0 ]] || { echo 'Execute como root (sudo).'; exit 1; }
squid -k parse -f "$arquivo"
backup=$(mktemp)
cp /etc/squid/squid.conf "$backup"
cp "$arquivo" /etc/squid/squid.conf
if command -v systemctl >/dev/null && [[ -d /run/systemd/system ]]; then
  if ! systemctl restart squid; then
    cp "$backup" /etc/squid/squid.conf
    systemctl restart squid
    rm -f "$backup"
    exit 1
  fi
else
  if ! squid -k reconfigure; then
    cp "$backup" /etc/squid/squid.conf
    squid -k reconfigure
    rm -f "$backup"
    exit 1
  fi
fi
rm -f "$backup"
# Permite que a reconfiguracao termine antes de iniciar os testes.
sleep 2
