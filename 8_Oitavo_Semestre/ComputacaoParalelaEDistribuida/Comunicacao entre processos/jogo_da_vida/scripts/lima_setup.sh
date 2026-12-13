#!/usr/bin/env bash
# Cria e configura dois nós MPI com VMs Lima (Ubuntu 24.04) neste Mac.
# Pode ser executado de novo sem problemas: pula o que já está feito.
#
#   no1 (lima-no1.internal) - nó mestre, de onde se roda o mpirun
#   no2 (lima-no2.internal) - nó trabalhador
#
# A rede "lima:user-v2" coloca as VMs na mesma sub-rede (192.168.104.0/24),
# com DNS próprio, então uma VM enxerga a outra pelo nome.
set -euo pipefail
cd "$(dirname "$0")/.."

NODES=(no1 no2)
CPUS=${CPUS:-4}
MEM=${MEM:-3}

for n in "${NODES[@]}"; do
    if ! limactl list -q | grep -qx "$n"; then
        echo "== criando VM $n ($CPUS vCPUs, ${MEM} GiB)"
        limactl create --tty=false --name="$n" --cpus="$CPUS" --memory="$MEM" --disk=10 \
            --network=lima:user-v2 template:ubuntu-24.04
    fi
    limactl list --format '{{.Status}}' "$n" | grep -q Running || limactl start --tty=false "$n"
done

for n in "${NODES[@]}"; do
    echo "== $n: pacotes (Open MPI, clang) e configuração do Open MPI"
    limactl shell --workdir / "$n" bash -c '
        command -v mpicc >/dev/null || {
            sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
            sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq build-essential clang openmpi-bin libopenmpi-dev python3 >/dev/null
        }
        mkdir -p ~/.openmpi
        # o Open MPI encurta "lima-no2.internal" para "lima-no2", que não resolve;
        # também restringe a comunicação à interface da rede entre as VMs
        printf "%s\n" "orte_keep_fqdn_hostnames = 1" "btl_tcp_if_include = eth0" "oob_tcp_if_include = eth0" \
            > ~/.openmpi/mca-params.conf'
done

echo "== SSH sem senha: no1 -> no1, no2"
PUB=$(limactl shell --workdir / no1 bash -c '
    test -f ~/.ssh/id_ed25519 || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
    # o Lima gera chaves de host novas a cada boot: não guardar as chaves
    # dessas VMs (rede privada do laboratório), senão o ssh recusa após reiniciar
    printf "Host lima-no*.internal\n  StrictHostKeyChecking no\n  UserKnownHostsFile /dev/null\n  LogLevel ERROR\n" > ~/.ssh/config
    chmod 600 ~/.ssh/config
    cat ~/.ssh/id_ed25519.pub')
for n in "${NODES[@]}"; do
    limactl shell --workdir / "$n" bash -c "grep -qF '$PUB' ~/.ssh/authorized_keys 2>/dev/null || echo '$PUB' >> ~/.ssh/authorized_keys"
done
limactl shell --workdir / no1 bash -c 'for h in lima-no1.internal lima-no2.internal; do ssh -o BatchMode=yes $h "echo \"  ok: \$(hostname), \$(nproc) vCPUs\""; done'

./scripts/lima_sync.sh

cat <<'EOF'

Pronto. Para rodar nos dois nós:
  limactl shell no1
  cd ~/jogo_da_vida
  mpirun --hostfile hosts_lima.txt -np 8 ./build/life_mpi -n 4096 -g 1000
EOF
