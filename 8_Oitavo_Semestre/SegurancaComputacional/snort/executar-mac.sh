#!/usr/bin/env bash
# Cria/inicia a VM, instala o laboratorio e copia as evidencias para esta pasta.
set -euo pipefail
cd -- "$(dirname -- "$0")"
if ! command -v limactl >/dev/null 2>&1; then
  echo 'Instale o Lima com: brew install lima' >&2
  exit 1
fi
if limactl list --format '{{.Name}}' | grep -qx atividade-snort; then
  limactl start --tty=false atividade-snort
else
  limactl start --tty=false --name=atividade-snort --mount-none vm.yaml
fi
# O destino usa /tmp para nao depender do nome do usuario Linux do Lima.
limactl shell atividade-snort -- sudo mkdir -p /opt/snort-atividade
limactl shell atividade-snort -- mkdir -p /tmp/snort-atividade-fontes
for arquivo in instalar.sh testar.sh trafego.py local.rules snort.conf; do
  limactl copy "$arquivo" "atividade-snort:/tmp/snort-atividade-fontes/$arquivo"
done
limactl shell atividade-snort -- sudo cp -a /tmp/snort-atividade-fontes/. /opt/snort-atividade/
mkdir -p evidencias
limactl list atividade-snort > evidencias/ambiente-vm.txt
limactl shell atividade-snort -- sudo bash /opt/snort-atividade/instalar.sh 2>&1 | tee evidencias/instalacao.txt
status=0
limactl shell atividade-snort -- sudo bash /opt/snort-atividade/testar.sh || status=$?
limactl shell atividade-snort -- sudo chmod -R a+rX /opt/snort-atividade/evidencias
limactl copy -r atividade-snort:/opt/snort-atividade/evidencias/. evidencias/
if [[ $status -ne 0 ]]; then
  echo 'Teste reprovado. Consulte os registros copiados em evidencias/.' >&2
  exit "$status"
fi
echo 'Laboratorio pronto. Evidencias copiadas para a pasta evidencias/.'
echo 'Para liberar a RAM: limactl stop atividade-snort'
