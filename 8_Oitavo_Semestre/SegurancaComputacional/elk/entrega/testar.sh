#!/usr/bin/env bash
# Verifica o lab ELK a partir do Mac e grava as evidências em ./evidencias/<timestamp>/
set -uo pipefail
cd -- "$(dirname -- "$0")"; source config.env
ES=localhost:9200; KB=localhost:5601; AUTH="elastic:$ELASTIC_PASSWORD"
OUT="evidencias/$(date -u +%Y%m%dT%H%M%SZ)"; mkdir -p "$OUT"
LOG="$OUT/resultado.txt"; falhas=0

ok()   { echo "[OK]    $*" | tee -a "$LOG"; }
erro() { echo "[FALHA] $*" | tee -a "$LOG"; falhas=$((falhas+1)); }
cont() { # índice consulta-KQL-simples -> número de docs nos últimos 5 min
  curl -s -u "$AUTH" "$ES/$1/_count" -H 'Content-Type: application/json' -d "{\"query\":{\"bool\":{\"filter\":[
    {\"term\":{\"event.dataset\":\"$2\"}},{\"range\":{\"@timestamp\":{\"gte\":\"now-${3:-5m}\"}}}]}}}" | jq -r '.count // 0'
}

echo "=== Teste do lab ELK — $(date) ===" | tee "$LOG"
limactl list > "$OUT/vms.txt"
for vm in "$ES_VM" "$KIBANA_VM" "$WEB_VM"; do
  st=$(limactl list --format '{{.Status}}' "$vm" 2>/dev/null)
  [[ "$st" == Running ]] && ok "VM $vm rodando" || erro "VM $vm está '$st'"
done

# VM1 — Elasticsearch
curl -s -u "$AUTH" "$ES" > "$OUT/elasticsearch-info.json"
curl -s -u "$AUTH" "$ES/_cluster/health?pretty" > "$OUT/cluster-health.json"
saude=$(jq -r .status "$OUT/cluster-health.json" 2>/dev/null)
[[ "$saude" == green || "$saude" == yellow ]] && ok "Elasticsearch $(jq -r .version.number "$OUT/elasticsearch-info.json") — cluster $saude" || erro "Elasticsearch não respondeu"
code=$(curl -s -o /dev/null -w '%{http_code}' "$ES")
[[ "$code" == 401 ]] && ok "Acesso sem senha ao Elasticsearch bloqueado (HTTP 401)" || erro "Acesso sem senha retornou HTTP $code"

# VM2 — Kibana
curl -s -u "$AUTH" "$KB/api/status" | jq '{versao:.version.number, status:.status.overall.level}' > "$OUT/kibana-status.json"
[[ "$(jq -r .status "$OUT/kibana-status.json")" == available ]] && ok "Kibana disponível em http://$KB" || erro "Kibana indisponível"
curl -s -u "$AUTH" "$KB/api/saved_objects/dashboard/lab-elk-visao-geral" | jq -e .attributes.title >/dev/null \
  && ok "Dashboard 'Lab ELK - Visão Geral' existe" || erro "Dashboard não encontrada"

# VM3 — serviços
limactl shell "$WEB_VM" systemctl is-active apache2 mysql filebeat metricbeat gerador-trafego > "$OUT/servicos-vm3.txt" 2>&1
[[ $(grep -cx active "$OUT/servicos-vm3.txt") -eq 5 ]] && ok "VM3: apache2, mysql, filebeat, metricbeat e gerador ativos" || erro "VM3: serviço parado (ver servicos-vm3.txt)"
limactl shell "$WEB_VM" curl -s localhost > "$OUT/site.html"
grep -q Teclado "$OUT/site.html" && ok "Site PHP consultando o MySQL" || erro "Site não retornou produtos do banco"

# Dados chegando (espera até 3 min por eventos recentes do Apache)
echo "==> Aguardando eventos recentes chegarem ao Elasticsearch..."
for _ in $(seq 1 36); do [[ $(cont 'filebeat-*' apache.access 2m) -gt 0 ]] && break; sleep 5; done
{
  echo "Documentos nos últimos 15 min por origem:"
  for d in apache.access apache.error mysql.error mysql.slowlog system.syslog system.auth; do
    printf '  filebeat   %-16s %s\n' "$d" "$(cont 'filebeat-*' $d 15m)"; done
  for d in system.cpu system.memory apache.status mysql.status; do
    printf '  metricbeat %-16s %s\n' "$d" "$(cont 'metricbeat-*' $d 15m)"; done
} | tee "$OUT/contagem-eventos.txt"
curl -s -u "$AUTH" "$ES/_cat/indices/.ds-*beat*?v&h=index,docs.count,store.size" > "$OUT/indices.txt"
[[ $(cont 'filebeat-*' apache.access 5m) -gt 0 ]]   && ok "Filebeat enviando logs do Apache"   || erro "Sem logs recentes do Apache"
[[ $(cont 'metricbeat-*' system.cpu 5m) -gt 0 ]]    && ok "Metricbeat enviando métricas da VM3" || erro "Sem métricas recentes"
[[ $(cont 'metricbeat-*' mysql.status 5m) -gt 0 ]]  && ok "Metricbeat monitorando o MySQL"     || erro "Sem métricas do MySQL"

# Simula um ataque e confirma que ele aparece no Elasticsearch
echo "==> Simulando varredura com user-agent 'Nikto'..."
limactl shell "$WEB_VM" bash -c 'for p in phpmyadmin wp-admin .env backup.zip config.php; do curl -s -o /dev/null -A "Nikto/2.5" localhost/$p; done'
achou=0
for _ in $(seq 1 12); do
  achou=$(curl -s -u "$AUTH" "$ES/filebeat-*/_count?q=user_agent.original:Nikto*" | jq -r '.count // 0')
  [[ $achou -gt 0 ]] && break; sleep 5
done
[[ $achou -gt 0 ]] && ok "Varredura 'Nikto' registrada no Elasticsearch ($achou requisições)" || erro "Varredura não apareceu no Elasticsearch"

echo | tee -a "$LOG"
if [[ $falhas -eq 0 ]]; then
  echo "RESULTADO: APROVADO — evidências em $OUT/" | tee -a "$LOG"
else
  echo "RESULTADO: $falhas falha(s) — evidências em $OUT/" | tee -a "$LOG"
fi
cp "$LOG" evidencias/ultima-execucao.txt
exit $falhas
