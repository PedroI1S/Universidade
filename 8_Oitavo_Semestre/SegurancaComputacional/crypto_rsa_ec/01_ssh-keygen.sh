#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/keys"

# RSA 2048 bits, formato PEM (compatível com OpenSSL)
ssh-keygen -t rsa -b 2048 -m PEM -N "" -f sshkeygen_rsa -C "rsa-sshkeygen"

# EC (curva NIST P-256, chamada "nistp256" pelo ssh-keygen), formato PEM
ssh-keygen -t ecdsa -b 256 -m PEM -N "" -f sshkeygen_ec -C "ec-sshkeygen"

echo "Chaves geradas em: $(pwd)"
ls -l sshkeygen_rsa sshkeygen_rsa.pub sshkeygen_ec sshkeygen_ec.pub
