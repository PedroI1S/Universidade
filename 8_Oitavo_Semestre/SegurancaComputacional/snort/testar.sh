#!/usr/bin/env bash
# Teste offline e captura real de seis frames em um par veth isolado.
set -euo pipefail
cd -- "$(dirname -- "$0")"
if [[ $EUID -ne 0 ]]; then
  echo 'Execute com sudo bash testar.sh.' >&2
  exit 1
fi
saida="evidencias/$(date -u +%Y%m%dT%H%M%SZ)-$$"
mkdir -p "$saida"
exec > >(tee "$saida/execucao.txt") 2>&1
echo "Evidencias: $saida"
date -Is
cat /etc/os-release
uname -a
snort -V
dpkg-query -W snort python3-scapy
echo '--- Regras instaladas ---'
cat /etc/snort/atividade/local.rules
cmp local.rules /etc/snort/atividade/local.rules
cmp snort.conf /etc/snort/atividade/snort.conf
snort -T -c /etc/snort/atividade/snort.conf > "$saida/validacao.txt" 2>&1
cat "$saida/validacao.txt"
/usr/bin/python3 trafego.py "$saida/casos.pcap"

verificar() {
  /usr/bin/python3 - "$1" <<'PY'
import collections
import pathlib
import re
import sys
texto = pathlib.Path(sys.argv[1]).read_text()
encontrados = collections.Counter(re.findall(r"\[1:(\d+):1\]", texto))
esperados = collections.Counter({"1000001": 1, "1000002": 1, "1000003": 1})
if encontrados != esperados:
    raise SystemExit(f"FALHA: esperado {dict(esperados)}, obtido {dict(encontrados)}")
enderecos = {
    "1000001": "192.0.2.30:40000 -> 192.0.2.10:9999",
    "1000002": "192.0.2.30:40002 -> 192.0.2.20:23",
    "1000003": "192.0.2.30 -> 192.0.2.20",
}
for sid, endereco in enderecos.items():
    linha = next(linha for linha in texto.splitlines() if f"[1:{sid}:1]" in linha)
    if endereco not in linha:
        raise SystemExit(f"FALHA: alerta {sid} disparou para outro pacote: {linha}")
print("APROVADO: exatamente um alerta de cada regra; controles sem alertas.")
PY
}

echo '--- Teste offline: seis pacotes, tres alertas esperados ---'
snort -q -A console -c /etc/snort/atividade/snort.conf \
  -r "$saida/casos.pcap" 2>&1 | tee "$saida/alertas-offline.txt"
verificar "$saida/alertas-offline.txt"

# Nomes reservados; nao remove nem reutiliza interfaces de outros processos.
if ip link show sc-snort0 >/dev/null 2>&1 || ip netns list | awk '{print $1}' | grep -qx sc-snort; then
  echo 'Interface/namespace sc-snort ja existe; verifique antes de repetir.' >&2
  exit 1
fi
snort_pid=''
namespace_criado=0
interface_criada=0
limpar() {
  if [[ -n "$snort_pid" ]]; then
    kill "$snort_pid" 2>/dev/null || true
    wait "$snort_pid" 2>/dev/null || true
  fi
  # Remover o par antes do namespace evita uma corrida com a exclusao automatica do veth.
  if [[ $interface_criada == 1 ]] && ip link show sc-snort0 >/dev/null 2>&1; then
    ip link del sc-snort0
  fi
  if [[ $namespace_criado == 1 ]]; then ip netns del sc-snort; fi
}
trap limpar EXIT
ip netns add sc-snort
namespace_criado=1
ip link add sc-snort0 type veth peer name sc-snort1
interface_criada=1
ip link set sc-snort1 netns sc-snort
# Sem IP, gateway ou encaminhamento: os frames ficam neste par virtual.
sysctl -qw net.ipv6.conf.sc-snort0.disable_ipv6=1
ip netns exec sc-snort sysctl -qw net.ipv6.conf.sc-snort1.disable_ipv6=1
ip link set sc-snort0 address 02:00:00:00:00:10 up
ip netns exec sc-snort ip link set sc-snort1 address 02:00:00:00:00:30 up

echo '--- Teste ao vivo: Snort captura na interface sc-snort0 ---'
timeout 20s stdbuf -oL -eL snort -A console -n 6 -i sc-snort0 \
  -c /etc/snort/atividade/snort.conf > "$saida/captura-ao-vivo.txt" 2>&1 &
snort_pid=$!
pronto=0
for tentativa in {1..100}; do
  if grep -q 'Commencing packet processing' "$saida/captura-ao-vivo.txt"; then
    pronto=1
    break
  fi
  if ! kill -0 "$snort_pid" 2>/dev/null; then break; fi
  sleep 0.1
done
if [[ $pronto != 1 ]]; then
  cat "$saida/captura-ao-vivo.txt"
  echo 'Snort nao iniciou a captura.' >&2
  exit 1
fi
ip netns exec sc-snort /usr/bin/python3 "$PWD/trafego.py" \
  "$PWD/$saida/casos.pcap" --enviar sc-snort1
if wait "$snort_pid"; then
  snort_pid=''
else
  status=$?
  snort_pid=''
  cat "$saida/captura-ao-vivo.txt"
  echo "Falha na captura ao vivo (status $status)." >&2
  exit "$status"
fi
cat "$saida/captura-ao-vivo.txt"
verificar "$saida/captura-ao-vivo.txt"
echo 'SUCESSO: as tres regras passaram nos testes offline e ao vivo.'
