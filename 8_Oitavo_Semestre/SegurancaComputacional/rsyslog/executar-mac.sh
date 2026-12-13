#!/usr/bin/env bash
# ==============================================================================
# executar-mac.sh - Automacao completa do Laboratorio de Rsyslog Server
# Cria/inicia a VM no Mac, instala o servidor, envia logs do macOS e do cliente Linux,
# executa testes e copia as evidencias geradas para a pasta local.
# ==============================================================================
set -euo pipefail
cd -- "$(dirname -- "$0")"

echo "============================================================"
echo " LABORATÓRIO: SERVIDOR CENTRAL DE LOGS (RSYSLOG)"
echo " Disciplina: Segurança Computacional - 8º Semestre"
echo "============================================================"

# 1. Verifica presenca do Lima
if ! command -v limactl >/dev/null 2>&1; then
  echo "[-] Lima nao encontrado. Instale com: brew install lima" >&2
  exit 1
fi

VM_NAME="atividade-logserver"

# 2. Inicia ou cria a VM Ubuntu
if limactl list -q | grep -Fxq "$VM_NAME"; then
  vm_status=$(limactl list --format '{{.Name}}:{{.Status}}' | grep "^${VM_NAME}:" | cut -d: -f2)
  if [[ "$vm_status" != "Running" ]]; then
    echo "[*] Iniciando VM: $VM_NAME..."
    limactl start --tty=false "$VM_NAME"
  else
    echo "[*] VM $VM_NAME ja esta em execucao."
  fi
else
  echo "[*] Criando nova VM Ubuntu com virtualizacao Apple Silicon: $VM_NAME..."
  limactl start --tty=false --name="$VM_NAME" --mount-none vm.yaml
fi

# 3. Prepara pastas e copia scripts para a VM
echo "[*] Copiando arquivos de configuracao e scripts para a VM..."
limactl shell "$VM_NAME" -- sudo mkdir -p /opt/rsyslog-lab
limactl shell "$VM_NAME" -- mkdir -p /tmp/rsyslog-lab-fontes

for arquivo in server-rsyslog.conf client-rsyslog.conf instalar.sh testar.sh linux_forwarder.py; do
  limactl copy "$arquivo" "$VM_NAME:/tmp/rsyslog-lab-fontes/$arquivo"
done

limactl shell "$VM_NAME" -- sudo cp -a /tmp/rsyslog-lab-fontes/. /opt/rsyslog-lab/
limactl shell "$VM_NAME" -- sudo chmod +x /opt/rsyslog-lab/instalar.sh /opt/rsyslog-lab/testar.sh /opt/rsyslog-lab/linux_forwarder.py

# 4. Executa a instalacao do servidor Rsyslog na VM
mkdir -p evidencias
limactl list "$VM_NAME" > evidencias/ambiente-vm.txt
echo "[*] Executando instalacao do servidor Rsyslog e do cliente Linux na VM..."
limactl shell "$VM_NAME" -- sudo bash -c 'cd /opt/rsyslog-lab && ./instalar.sh' 2>&1 | tee evidencias/instalacao.txt

# 5. Envia logs a partir do macOS (Macbook do aluno) via TCP e UDP
echo ""
echo "============================================================"
echo " ENCAMINHANDO LOGS REAIS DO MACOS (/var/log/install.log)"
echo "============================================================"
mac_host=$(hostname -s)
python3 forward_mac_logs.py --host 127.0.0.1 --port 50514 --proto tcp --hostname "$mac_host" --file /var/log/install.log --lines 5
python3 forward_mac_logs.py --host 127.0.0.1 --port 5140 --proto udp --hostname "$mac_host" --tag "mac-seguranca" --message "Evento auditado: conexao TLS segura iniciada pelo operador"

# 6. Executa a bateria de testes e coleta de evidencias
echo ""
echo "============================================================"
echo " EXECUTANDO BATERIA DE TESTES E COLETANDO EVIDENCIAS"
echo "============================================================"
status=0
limactl shell "$VM_NAME" -- sudo bash -c 'cd /opt/rsyslog-lab && ./testar.sh' || status=$?

# 7. Copia evidencias geradas na VM para o macOS
limactl shell "$VM_NAME" -- sudo chmod -R a+rX /opt/rsyslog-lab/evidencias
limactl copy -r "$VM_NAME:/opt/rsyslog-lab/evidencias/." evidencias/

if [[ $status -ne 0 ]]; then
  echo "[-] Bateria de testes reprovada. Consulte os registros em evidencias/." >&2
  exit "$status"
fi

echo ""
echo "============================================================"
echo " [SUCESSO] Laboratorio concluido com aprovacao total!"
echo " Evidencias salvas na pasta: ./evidencias/"
echo " Para parar a VM e liberar memoria RAM: limactl stop $VM_NAME"
echo "============================================================"
