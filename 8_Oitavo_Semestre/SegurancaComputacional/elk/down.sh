#!/usr/bin/env bash
# Para (stop) as 3 VMs. Para religar: ./start.sh. Para apagar: limactl delete -f elk-es elk-kibana elk-web
for vm in elk-web elk-kibana elk-es; do limactl stop "$vm"; done
