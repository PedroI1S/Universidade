#!/usr/bin/env bash
# VM2 — Kibana
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/config.env"; source "$DIR/common.sh"

apt-get install -y -q kibana
cat > /etc/kibana/kibana.yml <<YML
server.host: "0.0.0.0"
server.port: 5601
server.name: "elk-kibana"
elasticsearch.hosts: ["http://$ES_HOST:9200"]
elasticsearch.username: "kibana_system"
elasticsearch.password: "$KIBANA_SYSTEM_PASSWORD"
xpack.encryptedSavedObjects.encryptionKey: "$KIBANA_ENC_KEY"
logging.appenders.file.type: file
logging.appenders.file.fileName: /var/log/kibana/kibana.log
logging.appenders.file.layout.type: json
logging.root.appenders: [default, file]
YML
systemctl daemon-reload
systemctl enable --now kibana
echo "Aguardando Kibana ficar disponível..."
until curl -s localhost:5601/api/status | grep -q '"level":"available"'; do sleep 5; done
echo "VM2 OK — Kibana em http://localhost:5601 (usuário elastic)"
