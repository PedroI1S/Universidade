#!/bin/bash
set -euo pipefail
# Este entrypoint inicia uma nova sessao do container. O PID antigo pode
# apontar para PID 1 depois de um stop/start, impedindo o Squid de iniciar.
rm -f /run/squid.pid
ssh-keygen -A
/usr/sbin/sshd
nginx
cp /lab/squid-sem-bloqueio.conf /etc/squid/squid.conf
squid -k parse
exec squid -N
