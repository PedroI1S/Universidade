#!/bin/bash
# Executar em Linux, como root, no servidor de laboratorio.
# Opera apenas sobre a cadeia ATIVIDADE_FW; nao limpa outras regras.
set -euo pipefail
[[ $(id -u) == 0 ]] || { echo 'Execute como root (sudo).'; exit 1; }
case "${1:-}" in
  on)
    iptables -w -N ATIVIDADE_FW 2>/dev/null || iptables -w -S ATIVIDADE_FW >/dev/null
    iptables -w -F ATIVIDADE_FW
    # As tres regras da atividade:
    iptables -w -A ATIVIDADE_FW -p icmp --icmp-type echo-request -j DROP
    iptables -w -A ATIVIDADE_FW -p tcp --syn --dport 22 -j REJECT --reject-with tcp-reset
    iptables -w -A ATIVIDADE_FW -p tcp --dport 80 -j ACCEPT
    iptables -w -C INPUT -j ATIVIDADE_FW 2>/dev/null || iptables -w -I INPUT 1 -j ATIVIDADE_FW
    ;;
  off)
    if iptables -w -S ATIVIDADE_FW >/dev/null 2>&1; then
      while iptables -w -C INPUT -j ATIVIDADE_FW 2>/dev/null; do
        iptables -w -D INPUT -j ATIVIDADE_FW
      done
      iptables -w -F ATIVIDADE_FW
      iptables -w -X ATIVIDADE_FW
    fi
    ;;
  status) iptables -w -L -n -v --line-numbers ;;
  *) echo 'Uso: iptables.sh on|off|status'; exit 2 ;;
esac
