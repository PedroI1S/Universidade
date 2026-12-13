#!/usr/bin/env bash
# Cria/inicia as 3 VMs do lab ELK, provisiona as que ainda não existem,
# garante a dashboard, roda os testes e salva as evidências em ./evidencias/.
set -euo pipefail
cd -- "$(dirname -- "$0")"
DIR="$PWD"; source config.env
if ! command -v limactl >/dev/null 2>&1; then
  echo 'Instale o Lima com: brew install lima' >&2; exit 1
fi

subir() { # nome cpus memGiB discoGiB script
  if limactl list -q | grep -qx "$1"; then
    echo "==> Iniciando $1"
    limactl start --tty=false "$1" >/dev/null 2>&1 || true
  else
    echo "==> Criando $1 (primeira vez, leva alguns minutos)"
    limactl create --tty=false --name="$1" --cpus="$2" --memory="$3" --disk="$4" \
      --network=lima:user-v2 template:ubuntu-24.04
    limactl start --tty=false "$1"
    limactl shell --workdir / "$1" sudo bash "$DIR/$5"
  fi
}

subir "$ES_VM"     2 3 15 vm1-elasticsearch.sh
subir "$KIBANA_VM" 2 2 12 vm2-kibana.sh
subir "$WEB_VM"    2 2 12 vm3-web-beats.sh

echo "==> Aguardando o Kibana ficar disponível"
for _ in $(seq 1 60); do
  curl -s localhost:5601/api/status 2>/dev/null | grep -q '"level":"available"' && break; sleep 5
done

echo "==> Garantindo a dashboard 'Lab ELK - Visão Geral'"
python3 -I dashboard.py

bash testar.sh
