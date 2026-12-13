#!/bin/bash
# Duplo clique no Finder para executar os testes no Terminal do Mac.
set -euo pipefail
base=$(cd -- "$(dirname -- "$0")" && pwd)
cd "$base/laboratorio"
if ! docker info >/dev/null 2>&1; then
  echo 'Abra o Docker Desktop, espere iniciar e execute este arquivo novamente.'
  read -r -p 'Pressione Enter para fechar.'
  exit 1
fi
if docker image inspect atividade-firewall-servidor atividade-firewall-cliente >/dev/null 2>&1; then
  docker compose up -d --no-build
else
  docker compose up -d --build
fi
if [[ -t 1 ]]; then clear || true; fi
echo 'PRONTO PARA GRAVAR — NAO PRECISA DIGITAR COMANDOS'
echo '1. Shift + Command + 5: escolha GRAVAR A TELA INTEIRA e ative o microfone.'
echo '2. Inicie a gravacao. Volte aqui e pressione Enter.'
echo '3. Acompanhe FALAS-APRESENTACAO.md fora da area gravada e avance com Enter.'
read -r -p 'Quando a gravacao estiver pronta, pressione Enter.'
ATIVIDADE_INTERATIVA=1 bash testar.sh 2>&1 | tee "$base/evidencias.txt"
echo 'Testes terminados. Squid bloqueado; regras de iptables removidas.'
echo
echo 'DESAFIO: agora mude para o Safari e mostre o Dashboard do pfSense.'
echo 'Mostre a versao 2.9.0 e o quadro Interfaces com WAN e LAN.'
echo
echo 'PARE A GRAVACAO. Depois volte aqui para fechar.'
read -r -p 'Pressione Enter somente depois de parar a gravacao. '
