#!/usr/bin/env bash
# Roteiro interativo do vídeo: cada Enter [N] na tela corresponde ao ⏎ N do video.md.
#   Enter = executar · p + Enter = pular · q + Enter = sair
set -uo pipefail
cd -- "$(dirname -- "$0")"
source config.env
KB="http://localhost:5601"
ABRIR="${ABRIR:-open}"   # ABRIR=echo para testar sem abrir o navegador

B=$'\e[1m'; D=$'\e[2m'; G=$'\e[32m'; C=$'\e[36m'; Y=$'\e[33m'; R=$'\e[0m'

N=0
esperar() { # mostra o número do Enter e lê a tecla; retorna 1 se for para pular
  local r; N=$((N+1)); printf '%s' "${D}  ↵ [$N] $1${R}"; read -r r || r=""
  printf '\r\e[2K'
  [[ "$r" == q ]] && { echo "Saindo."; exit 0; }
  [[ "$r" == p ]] && return 1
  return 0
}

secao() { # título da seção (limpa a tela)
  esperar "próxima tela: $1" || true
  clear
  echo "${B}${C}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${R}"
  echo "${B}${C}  $1${R}"
  echo "${B}${C}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${R}"
  echo
}

rodar() { # mostra o comando como se fosse digitado e executa após Enter
  echo "${B}${G}\$${R} ${B}$1${R}"
  esperar "executar" || { echo "${D}  (pulado)${R}"; echo; return; }
  bash -c "$1"
  echo
}

url_kibana() { # caminho + _a/_g em rison -> URL codificada
  python3 -I -c 'import sys, urllib.parse as u
print(sys.argv[1] + u.quote(sys.argv[2], safe="=&(),:!*-_./~"))' "$KB$1" "$2"
}

navegador() { # descricao caminho [estado-rison]
  echo "${B}${Y}🌐 $1${R}"
  esperar "abrir no navegador" || { echo "${D}  (pulado)${R}"; echo; return; }
  $ABRIR "$(url_kibana "$2" "${3:-}")"
  echo "${D}  aberto no navegador${R}"; echo
}

descobrir() { # descricao data-view consulta-KQL [colunas]
  local cols="${4:-}"
  local a="_a=(${cols:+columns:!($cols),}dataSource:(dataViewId:'$2',type:dataView),query:(language:kuery,query:'$3'))"
  navegador "$1" "/app/discover#/?" "$a&_g=(time:(from:now-30m,to:now))"
}

# ---------------------------------------------------------------- preparação
clear
echo "${B}Roteiro interativo — Lab ELK${R}"
parado=0
for vm in "$ES_VM" "$KIBANA_VM" "$WEB_VM"; do
  [[ "$(limactl list --format '{{.Status}}' "$vm" 2>/dev/null)" == Running ]] || parado=1
done
if [[ $parado -eq 1 ]]; then
  echo "Ligando as VMs (não grave esta parte)..."
  bash start.sh >/dev/null 2>&1
fi
printf 'Aguardando o Kibana'
for _ in $(seq 1 60); do
  curl -s "$KB/api/status" | grep -q '"level":"available"' && break; printf '.'; sleep 5
done
echo " pronto."
echo
echo "Deixe o navegador logado no Kibana (${B}elastic${R} / ${B}$ELASTIC_PASSWORD${R})."
echo "Comece a gravar e aperte Enter."

# ---------------------------------------------------------------- ⏎ 1
secao "1. Arquitetura"
cat <<'DIAGRAMA'
                    Mac — navegador em http://localhost:5601
  ┌──────────────────────── rede Lima user-v2 ────────────────────────────┐
  │                                                                        │
  │  VM1 elk-es             VM2 elk-kibana          VM3 elk-web            │
  │  Elasticsearch :9200 ◄─ Kibana :5601            Apache + PHP           │
  │        ▲                                        MySQL                  │
  │        └──────── logs e métricas ────────────── Filebeat + Metricbeat  │
  └────────────────────────────────────────────────────────────────────────┘
DIAGRAMA
echo

# ---------------------------------------------------------------- ⏎ 2–3
secao "2. As VMs"
rodar "limactl list | grep -E 'NAME|elk'"

# ---------------------------------------------------------------- ⏎ 4–7
secao "3. VM1 — Elasticsearch"
rodar "limactl shell elk-es sudo cat /etc/elasticsearch/elasticsearch.yml"
rodar "curl -s -u elastic:$ELASTIC_PASSWORD 'localhost:9200/_cluster/health?pretty' | head -4"
rodar "curl -si localhost:9200 | head -1"

# ---------------------------------------------------------------- ⏎ 8–9
secao "4. VM2 — Kibana"
rodar "limactl shell elk-kibana sudo cat /etc/kibana/kibana.yml | head -7"

# ---------------------------------------------------------------- ⏎ 10–14
secao "5. VM3 — Apache, MySQL, Filebeat e Metricbeat"
rodar "limactl shell elk-web curl -s localhost"
rodar "limactl shell elk-web sudo cat /etc/filebeat/filebeat.yml | grep -A4 output.elasticsearch"
rodar "limactl shell elk-web bash -c 'ls /etc/filebeat/modules.d /etc/metricbeat/modules.d | grep -v disabled'"
rodar "curl -s -u elastic:$ELASTIC_PASSWORD 'localhost:9200/_cat/indices/.ds-*beat*?v&h=index,docs.count'"

# ---------------------------------------------------------------- ⏎ 15–18
COLS="url.original,http.response.status_code,user_agent.original"
secao "6. Kibana — Discover"
descobrir "Discover: acessos ao Apache" "filebeat-*" 'event.dataset : "apache.access"' "$COLS"
descobrir "Discover: ataques com sqlmap" "filebeat-*" 'user_agent.original : sqlmap*' "$COLS"
descobrir "Discover: métricas de CPU da VM3" "metricbeat-*" 'metricset.name : "cpu"'

# ---------------------------------------------------------------- ⏎ 19–21
secao "7. Dashboard"
navegador "Dashboard: Lab ELK - Visão Geral" "/app/dashboards#/view/lab-elk-visao-geral"
rodar "limactl shell elk-web bash -c 'for i in \$(seq 1 30); do curl -s -o /dev/null -A Nikto/2.5 localhost/phpmyadmin; done; echo 30 requisições do Nikto enviadas'"

# ---------------------------------------------------------------- ⏎ 22–23
secao "8. Conclusão"
cat <<'FIM'
  Elasticsearch  →  armazena e indexa
  Kibana         →  busca e visualiza
  Beats          →  coletam logs e métricas

  Segurança: tudo centralizado, ataques visíveis em tempo real.
FIM
echo
esperar "fim — Enter para sair" || true
echo "Para desligar o lab: ./down.sh"
