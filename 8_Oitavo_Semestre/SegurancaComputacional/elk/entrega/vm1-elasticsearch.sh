#!/usr/bin/env bash
# VM1 — Elasticsearch
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/config.env"; source "$DIR/common.sh"

apt-get install -y -q elasticsearch

# Configuração: nó único, escutando em todas as interfaces, autenticação ligada, HTTP sem TLS (lab)
cat > /etc/elasticsearch/elasticsearch.yml <<YML
cluster.name: elk-lab
node.name: es01
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
network.host: 0.0.0.0
http.port: 9200
discovery.type: single-node
xpack.security.enabled: true
xpack.security.enrollment.enabled: false
xpack.security.http.ssl.enabled: false
xpack.security.transport.ssl.enabled: false
YML
# Remove segredos de TLS gerados pela autoconfiguração do pacote (não usados aqui)
for k in xpack.security.http.ssl.keystore.secure_password xpack.security.transport.ssl.keystore.secure_password xpack.security.transport.ssl.truststore.secure_password; do
  /usr/share/elasticsearch/bin/elasticsearch-keystore remove "$k" 2>/dev/null || true
done
# Heap de 1 GB (VM tem 3 GB)
echo -e "-Xms1g\n-Xmx1g" > /etc/elasticsearch/jvm.options.d/heap.options

systemctl daemon-reload
systemctl enable --now elasticsearch
until curl -s -o /dev/null localhost:9200; do sleep 3; done

# Define a senha do usuário elastic e do kibana_system
GEN=$(/usr/share/elasticsearch/bin/elasticsearch-reset-password -u elastic -b -s)
curl -sf -u "elastic:$GEN" -X POST localhost:9200/_security/user/elastic/_password \
  -H 'Content-Type: application/json' -d "{\"password\":\"$ELASTIC_PASSWORD\"}"
curl -sf -u "elastic:$ELASTIC_PASSWORD" -X POST localhost:9200/_security/user/kibana_system/_password \
  -H 'Content-Type: application/json' -d "{\"password\":\"$KIBANA_SYSTEM_PASSWORD\"}"
curl -s -u "elastic:$ELASTIC_PASSWORD" localhost:9200
echo "VM1 OK — Elasticsearch rodando"
