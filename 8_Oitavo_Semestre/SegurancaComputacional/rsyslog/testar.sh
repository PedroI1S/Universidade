#!/usr/bin/env bash
# ==============================================================================
# testar.sh - Bateria de testes e coleta de evidencias do Servidor de Logs
# Executado dentro da VM Ubuntu
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "[-] Execute com sudo bash testar.sh." >&2
  exit 1
fi

saida="/opt/rsyslog-lab/evidencias/$(date -u +%Y%m%dT%H%M%SZ)-$$"
mkdir -p "$saida"
exec > >(tee "$saida/execucao.txt") 2>&1

echo "============================================================"
echo " BATERIA DE TESTES - SERVIDOR RSYSLOG & OBTENCAO DE LOGS"
echo " Data/Hora: $(date -Is)"
echo " Diretorio de Evidencias: $saida"
echo "============================================================"

echo ""
echo "--- 1. Informacoes do Sistema e Versao do Rsyslog ---"
cat /etc/os-release | grep -E 'PRETTY_NAME|VERSION='
uname -a
rsyslogd -v | head -n 3

echo ""
echo "--- 2. Validacao Sintatica da Configuracao (/etc/rsyslog.conf) ---"
rsyslogd -N1 > "$saida/validacao-sintaxe.txt" 2>&1
cat "$saida/validacao-sintaxe.txt"

echo ""
echo "--- 3. Verificacao de Portas de Escuta (Sockets UDP e TCP) ---"
ss -4tulpn | grep -E '514|50514' | tee "$saida/portas-ativas.txt"

echo ""
echo "--- 4. Teste de Obtencao Local via imfile (/var/log/servidor-local.log) ---"
ts_local=$(date +"%Y-%m-%d %H:%M:%S")
echo "[$ts_local] AUDIT-KERNEL Alerta de integridade disparado localmente pelo host server" >> /var/log/servidor-local.log
sleep 2

if [[ -f /var/log/remotelogs/servidor-local/servidor-auditoria.log ]]; then
  echo "[OK] Registro obtido com sucesso via imfile em /var/log/remotelogs/servidor-local/servidor-auditoria.log:"
  tail -n 1 /var/log/remotelogs/servidor-local/servidor-auditoria.log
else
  echo "[!] Arquivo /var/log/remotelogs/servidor-local/servidor-auditoria.log ainda nao gerado."
fi

echo ""
echo "--- 5. Teste de Obtencao a partir de Arquivos do Cliente Linux (/var/log/cliente01/) ---"
ts_cliente=$(date +"%Y-%m-%d %H:%M:%S")
echo "[$ts_cliente] INFO WebServer: Requisicao HTTP 200 GET /api/v1/checkout realizada com sucesso" >> /var/log/cliente01/app.log
echo "[$ts_cliente] WARN AuthSystem: Tentativa de login suspeita para usuario root originada em 10.0.0.99" >> /var/log/cliente01/auth.log
sleep 2

# Forca o envio caso o servico nao tenha feito o pooling imediato
/usr/bin/python3 /opt/rsyslog-lab/linux_forwarder.py --host 127.0.0.1 --port 50514 --proto tcp --hostname cliente-linux-01

echo ""
echo "--- 6. Estrutura de Arquivos em /var/log/remotelogs/ ---"
ls -laR /var/log/remotelogs/ | tee "$saida/arvore-remotelogs.txt"

echo ""
echo "--- 7. Ultimos Registros do Log Central Consolidado ---"
if [[ -f /var/log/remotelogs/central.log ]]; then
  tail -n 15 /var/log/remotelogs/central.log | tee "$saida/central-recentes.log"
fi

echo ""
echo "--- 8. Analise de Conformidade dos Testes ---"
status=0

if ! grep -q "50514" "$saida/portas-ativas.txt"; then
  echo "[FALHA] Porta 50514/TCP nao esta em modo LISTEN!"
  status=1
fi

if ! grep -q "514" "$saida/portas-ativas.txt"; then
  echo "[FALHA] Porta 514/UDP ou 514/TCP nao esta ativa!"
  status=1
fi

if [[ ! -d /var/log/remotelogs ]]; then
  echo "[FALHA] Diretorio /var/log/remotelogs nao existe!"
  status=1
fi

echo ""
if [[ $status -eq 0 ]]; then
  echo "============================================================"
  echo " [APROVADO] Todos os testes do Servidor Rsyslog passaram!"
  echo "============================================================"
else
  echo "============================================================"
  echo " [REPROVADO] Um ou mais testes falharam. Verifique os logs."
  echo "============================================================"
fi

exit $status
