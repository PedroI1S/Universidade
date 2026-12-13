#!/bin/bash
# Evidencias reais de rede, sem autenticar em sites ou em SSH.
set -euo pipefail
cd -- "$(dirname -- "$0")"
dc() { docker compose "$@"; }
cliente() { dc exec -T cliente "$@"; }
servidor() { dc exec -T servidor "$@"; }
pausa() {
  if [[ "${ATIVIDADE_INTERATIVA:-0}" == 1 ]]; then
    printf '\nPAUSA — %s\n\n' "$1"
    read -r -p 'Pressione Enter para continuar. '
    echo
  fi
}
mudar_squid() {
  local diagnostico
  if ! diagnostico=$(servidor /lab/squid-modo.sh "$1" 2>&1); then
    printf '%s\n' "$diagnostico"
    return 1
  fi
}
trap 'servidor /lab/iptables.sh off >/dev/null 2>&1 || true' EXIT
echo 'VERSOES INSTALADAS'
servidor dpkg-query -W iptables squid nginx openssh-server
pausa '1. Programas instalados'
servidor /lab/iptables.sh off
echo 'IPTABLES: SEM AS REGRAS DA ATIVIDADE'
cliente ping -c 2 -W 2 servidor
cliente bash -c 'timeout 4 nc servidor 22 | head -n 1' || true
cliente nc -z -w 3 servidor 22
cliente curl --noproxy '*' -fsS --max-time 10 -w '\nHTTP=%{http_code}\n' http://servidor/
pausa '2. iptables sem as regras'
servidor /lab/iptables.sh on
echo 'IPTABLES: COM AS TRES REGRAS'
servidor iptables -S ATIVIDADE_FW
echo 'TRECHO DO CODIGO iptables.sh: AS TRES REGRAS'
servidor sed -n '/# As tres regras da atividade:/,/--dport 80/p' /lab/iptables.sh
pausa '3. Codigo das tres regras'
if cliente ping -c 2 -W 2 servidor; then echo 'FALHA: ICMP passou'; exit 1; fi
echo 'OK: ICMP bloqueado'
if cliente nc -zv -w 3 servidor 22; then echo 'FALHA: SSH passou'; exit 1; fi
echo 'OK: nova conexao SSH rejeitada'
cliente curl --noproxy '*' -fsS --max-time 10 -w '\nHTTP=%{http_code}\n' http://servidor/
servidor iptables -L ATIVIDADE_FW -n -v --line-numbers
pausa '4. iptables com as regras'
servidor /lab/iptables.sh off
echo 'SQUID: SEM BLOQUEIO (HTTPS CONNECT deve retornar 200)'
mudar_squid livre
pausa '5. Squid: inicio dos testes'
for dominio in www.instagram.com www.google.com www.utfpr.edu.br example.com; do
  saida=$(cliente curl --noproxy '' -x http://servidor:3128 --max-time 30 -sS -o /dev/null \
    -w 'CONNECT=%{http_connect} HTTP_ORIGEM=%{http_code}' "https://$dominio/" 2>&1) || true
  echo "$dominio: $saida"
  [[ "$saida" == *'CONNECT=200'* ]] || { echo 'Nao foi comprovado acesso via tunel; verifique Internet/DNS.'; exit 1; }
done
pausa '6. Squid sem bloqueio'
echo 'SQUID: COM BLOQUEIO (HTTPS CONNECT deve retornar 403)'
mudar_squid bloqueado
echo 'TRECHO DO CODIGO squid-com-bloqueio.conf: ACLs E ORDEM DAS REGRAS'
servidor sed -n '/acl instagram/,/http_access allow clientes_lab/p' /lab/squid-com-bloqueio.conf
pausa '7. Codigo das ACLs do Squid'
for dominio in www.instagram.com www.google.com www.utfpr.edu.br; do
  saida=$(cliente curl --noproxy '' -x http://servidor:3128 --max-time 15 -sS -o /dev/null \
    -w 'CONNECT=%{http_connect} HTTP_ORIGEM=%{http_code}' "https://$dominio/" 2>&1) || true
  echo "$dominio: $saida"
  [[ "$saida" == *'CONNECT=403'* ]] || { echo 'FALHA: ausencia da negativa esperada'; exit 1; }
done
echo 'CONTROLE: site sem os termos segue permitido'
cliente curl --noproxy '' -x http://servidor:3128 --max-time 30 -fsS -o /dev/null \
  -w 'example.com: CONNECT=%{http_connect} HTTP=%{http_code}\n' https://example.com/
echo 'HTTP: termo no caminho, sem depender de DNS externo'
for caminho in google Utfpr; do
  codigo=$(cliente curl --noproxy '' -x http://servidor:3128 --max-time 10 -sS -o /dev/null \
    -w '%{http_code}' "http://servidor/$caminho")
  echo "http://servidor/$caminho -> $codigo"
  [[ "$codigo" == 403 ]] || exit 1
done
echo 'LOG DO SQUID (ultimas requisicoes)'
servidor tail -n 25 /var/log/squid/access.log
pausa '8. Squid com bloqueio e registros'
echo 'VERIFICACAO CONCLUIDA'
