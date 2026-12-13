#!/bin/bash
# Prepara o alvo DVWA (o aplicativo vulneravel que vem no Metasploitable)
# DENTRO da VM Kali. Execute com: limactl shell kali sudo bash -s < scripts/preparar_alvo.sh
set -euo pipefail

BASE="http://127.0.0.1/dvwa"
JAR=/tmp/dvwa-setup-cookies.txt

echo "=== [1/5] Pacotes ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends \
  apache2 php libapache2-mod-php php-mysql php-gd mariadb-server curl ca-certificates git

echo "=== [2/5] Servicos ==="
service mariadb start
service apache2 start

echo "=== [3/5] Banco de dados ==="
mysql -uroot <<'SQL'
CREATE DATABASE IF NOT EXISTS dvwa;
CREATE USER IF NOT EXISTS 'dvwa'@'localhost' IDENTIFIED BY 'password';
GRANT ALL ON dvwa.* TO 'dvwa'@'localhost';
FLUSH PRIVILEGES;
SQL

echo "=== [4/5] DVWA ==="
cd /var/www/html
rm -rf dvwa DVWA-master dvwa.tar.gz
curl -fsSL -o dvwa.tar.gz https://github.com/digininja/DVWA/archive/refs/heads/master.tar.gz
tar -xzf dvwa.tar.gz
mv DVWA-master dvwa
cp dvwa/config/config.inc.php.dist dvwa/config/config.inc.php

python3 - <<'PY'
import re
p = "/var/www/html/dvwa/config/config.inc.php"
s = open(p).read()
# Substitui qualquer forma da linha (getenv(...) ?: 'p@ssw0rd' ou valor literal)
s = re.sub(r"(\$_DVWA\[ 'db_password' \] = ).*", r"\1'password';", s)
# O padrao fresco do DVWA vem com 'medium'; forcar 'low'
s = re.sub(r"(\$_DVWA\[ 'default_security_level' \] = ).*", r"\1'low';", s)
open(p, "w").write(s)
PY

grep -E "db_user|db_password|db_database|default_security_level" dvwa/config/config.inc.php | grep -v WARNING
chown -R www-data:www-data dvwa
chmod -R 755 dvwa
service apache2 restart

echo "=== [5/5] Criar tabelas (com token CSRF) ==="
rm -f "$JAR"
HTML=$(curl -s -c "$JAR" "$BASE/setup.php")
TOKEN=$(printf '%s' "$HTML" | sed -nE "s/.*name='user_token' value='([^']+)'.*/\1/p" | head -1)
curl -s -b "$JAR" -c "$JAR" -X POST \
  --data-urlencode 'create_db=Create / Reset Database' \
  --data-urlencode "user_token=$TOKEN" \
  "$BASE/setup.php" -o /tmp/dvwa-setup-final.html
mysql -udvwa -ppassword dvwa -e 'SHOW TABLES;'

echo "=== Verificacao ==="
curl -s -o /dev/null -w "login.php -> HTTP %{http_code}\n" "$BASE/login.php"
echo "Pronto. Credenciais DVWA: admin / password"
echo "Para rodar os testes: limactl shell kali bash -s < scripts/executar_testes.sh"
