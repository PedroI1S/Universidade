#!/usr/bin/env bash
# Executar dentro do Ubuntu 24.04, com sudo.
set -euo pipefail
cd -- "$(dirname -- "$0")"
if [[ $EUID -ne 0 ]]; then
  echo 'Execute com sudo bash instalar.sh.' >&2
  exit 1
fi
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends snort python3-scapy iproute2
# A atividade usa processos explicitos e uma configuracao separada.
systemctl stop snort.service
systemctl disable snort.service
if systemctl is-active --quiet snort.service; then
  echo 'O servico automatico do Snort nao foi interrompido.' >&2
  exit 1
fi
install -d /etc/snort/atividade
install -m 644 local.rules snort.conf /etc/snort/atividade/
snort -V
snort -T -c /etc/snort/atividade/snort.conf
