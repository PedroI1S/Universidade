#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/keys"

# ---- RSA 2048 bits ----
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out openssl_rsa_priv.pem
openssl pkey -in openssl_rsa_priv.pem -pubout -out openssl_rsa_pub.pem

# ---- EC (curva prime256v1 / P-256) ----
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:prime256v1 -out openssl_ec_priv.pem
openssl pkey -in openssl_ec_priv.pem -pubout -out openssl_ec_pub.pem

echo "Chaves geradas em: $(pwd)"
ls -l openssl_rsa_priv.pem openssl_rsa_pub.pem openssl_ec_priv.pem openssl_ec_pub.pem
