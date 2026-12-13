#!/usr/bin/env bash
# Religa as 3 VMs (Elasticsearch primeiro). Kibana leva ~1 min para ficar disponível.
for vm in elk-es elk-kibana elk-web; do limactl start "$vm"; done
