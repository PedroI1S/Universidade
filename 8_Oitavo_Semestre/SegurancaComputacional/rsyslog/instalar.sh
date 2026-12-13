#!/usr/bin/env bash
# ==============================================================================
# instalar.sh - Script de Instalacao e Configuracao do Rsyslog Server e Cliente
# Executado dentro da VM Ubuntu
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "[-] Este script precisa ser executado com privilegios de root (sudo bash instalar.sh)." >&2
  exit 1
fi

echo "============================================================"
echo " [1/6] Atualizando pacotes e verificando instalacao do Rsyslog"
echo "============================================================"
apt-get update -y
apt-get install -y --no-install-recommends rsyslog python3 ufw net-tools curl

echo "============================================================"
echo " [2/6] Criando diretorios de logs e definindo permissoes"
echo "============================================================"
mkdir -p /var/log/remotelogs
mkdir -p /var/log/cliente01
mkdir -p /var/spool/rsyslog
mkdir -p /opt/rsyslog-lab

# Arquivos de log para demonstracao de obtencao a partir de arquivos (/var/log)
touch /var/log/servidor-local.log
touch /var/log/cliente01/app.log
touch /var/log/cliente01/auth.log

chown -R syslog:adm /var/log/remotelogs
chmod 755 /var/log/remotelogs
chmod 666 /var/log/servidor-local.log
chmod 777 /var/log/cliente01
chmod 666 /var/log/cliente01/*.log

echo "============================================================"
echo " [3/6] Instalando configuracao do Servidor Rsyslog (/etc/rsyslog.d/)"
echo "============================================================"
cp -f server-rsyslog.conf /etc/rsyslog.d/00-logserver.conf
chmod 644 /etc/rsyslog.d/00-logserver.conf
chmod 755 /opt/rsyslog-lab/linux_forwarder.py

echo "============================================================"
echo " [4/6] Validando sintaxe da configuracao do Rsyslog"
echo "============================================================"
rsyslogd -N1

echo "============================================================"
echo " [5/6] Configurando regras de Firewall (UFW)"
echo "============================================================"
if command -v ufw >/dev/null 2>&1; then
  ufw allow 514/udp comment "Syslog UDP padrao" || true
  ufw allow 5140/udp comment "Syslog UDP encaminhada" || true
  ufw allow 514/tcp comment "Syslog TCP padrao" || true
  ufw allow 50514/tcp comment "Syslog TCP seguro" || true
fi

echo "============================================================"
echo " [6/6] Reiniciando e habilitando os servicos"
echo "============================================================"
systemctl restart rsyslog
systemctl enable rsyslog

# Criando servico systemd para o Cliente Linux em segundo plano
cat << "EOF" > /etc/systemd/system/cliente-linux-forwarder.service
[Unit]
Description=Agente Cliente Linux - Monitoramento e Envio de Logs (/var/log/)
After=rsyslog.service network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/rsyslog-lab/linux_forwarder.py --host 127.0.0.1 --port 50514 --proto tcp --hostname cliente-linux-01 --daemon
Restart=always
RestartSec=2
User=root

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl restart cliente-linux-forwarder.service
systemctl enable cliente-linux-forwarder.service

echo ""
echo "============================================================"
echo " [OK] Instalacao concluida com sucesso!"
echo " Servidor Rsyslog ativo nas portas:"
ss -4tulpn | grep -E '514|50514' || true
echo "============================================================"
