#!/bin/bash
# Prepara um Apache Tomcat 9 com credenciais padrao fracas (tomcat:s3cret),
# equivalente ao Tomcat Manager do Metasploitable. Roda DENTRO da VM Kali.
# Uso: limactl shell kali sudo bash -s < scripts/preparar_tomcat.sh
set -euo pipefail

TC_VERSION=9.0.124
TC_DIR=/opt/tomcat9
TC_URL="https://archive.apache.org/dist/tomcat/tomcat-9/v${TC_VERSION}/bin/apache-tomcat-${TC_VERSION}.tar.gz"

echo "=== [1/4] Java ==="
if ! command -v java >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y --no-install-recommends default-jre-headless
fi
java -version 2>&1 | head -1

echo "=== [2/4] Tomcat ${TC_VERSION} ==="
if [ ! -x "$TC_DIR/bin/startup.sh" ]; then
  cd /opt
  rm -rf "apache-tomcat-${TC_VERSION}" tomcat.tar.gz
  curl -fsSL -o tomcat.tar.gz "$TC_URL"
  tar -xzf tomcat.tar.gz
  mv "apache-tomcat-${TC_VERSION}" tomcat9
  rm -f tomcat.tar.gz
else
  echo "ja instalado em $TC_DIR"
fi

echo "=== [3/4] Configuracao (usuario fraco + manager liberado) ==="
python3 - <<'PY'
import re

# Usuario com credencial fraca e role manager-script (usada pelo msf)
p = '/opt/tomcat9/conf/tomcat-users.xml'
s = open(p).read()
users = '''<tomcat-users>
  <role rolename="manager-gui"/>
  <role rolename="manager-script"/>
  <user username="tomcat" password="s3cret" roles="manager-gui,manager-script"/>
</tomcat-users>'''
s = re.sub(r'<tomcat-users\b.*?</tomcat-users>', users, s, flags=re.S)
open(p, 'w').write(s)

# Remove a restricao RemoteAddrValve que so permite localhost
p = '/opt/tomcat9/webapps/manager/META-INF/context.xml'
s = open(p).read()
s = re.sub(r'<Valve\b.*?/>', '', s, flags=re.S)
open(p, 'w').write(s)
PY

echo "=== [4/4] Iniciar e verificar ==="
export JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
# Se ja estiver rodando, reinicia para aplicar a config
"$TC_DIR/bin/shutdown.sh" 2>/dev/null || true
sleep 2
"$TC_DIR/bin/startup.sh"
sleep 6
curl -s -o /dev/null -w "Tomcat raiz      -> HTTP %{http_code}\n" http://127.0.0.1:8080/
curl -s -u tomcat:s3cret -o /dev/null -w "Manager (login)  -> HTTP %{http_code}\n" http://127.0.0.1:8080/manager/html
echo "Alvo pronto: http://127.0.0.1:8080  (tomcat / s3cret)"
