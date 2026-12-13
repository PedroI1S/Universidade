#!/usr/bin/env bash
# VM3 — Apache + PHP + MySQL + Filebeat + Metricbeat
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"; source "$DIR/config.env"; source "$DIR/common.sh"

apt-get install -y -q apache2 libapache2-mod-php php-mysql mysql-server rsyslog filebeat metricbeat
systemctl enable --now rsyslog apache2 mysql

# ---------- MySQL: banco "loja", usuário da aplicação, usuário de monitoramento, slow log ----------
cat > /etc/mysql/mysql.conf.d/lab.cnf <<CNF
[mysqld]
bind-address = 127.0.0.1
log_error = /var/log/mysql/error.log
slow_query_log = 1
slow_query_log_file = /var/log/mysql/mysql-slow.log
long_query_time = 0.2
CNF
systemctl restart mysql
mysql <<SQL
CREATE DATABASE IF NOT EXISTS loja;
CREATE USER IF NOT EXISTS 'loja'@'localhost' IDENTIFIED BY '$MYSQL_APP_PASSWORD';
GRANT ALL ON loja.* TO 'loja'@'localhost';
CREATE USER IF NOT EXISTS 'monitor'@'127.0.0.1' IDENTIFIED BY '$MYSQL_MONITOR_PASSWORD';
GRANT PROCESS, REPLICATION CLIENT, SELECT ON *.* TO 'monitor'@'127.0.0.1';
USE loja;
CREATE TABLE IF NOT EXISTS produtos (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(80), preco DECIMAL(8,2));
INSERT INTO produtos (nome, preco) SELECT * FROM (SELECT 'Teclado',149.90 UNION SELECT 'Mouse',79.90 UNION SELECT 'Monitor',899.00 UNION SELECT 'Headset',249.90) t
  WHERE NOT EXISTS (SELECT 1 FROM produtos);
FLUSH PRIVILEGES;
SQL

# ---------- Apache: site PHP simples que consulta o MySQL ----------
rm -f /var/www/html/index.html
cat > /var/www/html/index.php <<PHP
<?php
\$db = new mysqli('localhost', 'loja', '$MYSQL_APP_PASSWORD', 'loja');
echo "<h1>Loja Lab ELK</h1><ul>";
foreach (\$db->query('SELECT nome, preco FROM produtos') as \$p) echo "<li>{\$p['nome']} - R\$ {\$p['preco']}</li>";
echo "</ul>";
PHP
cat > /var/www/html/lento.php <<PHP
<?php
\$db = new mysqli('localhost', 'loja', '$MYSQL_APP_PASSWORD', 'loja');
\$db->query('SELECT SLEEP(0.5), COUNT(*) FROM produtos');
echo "consulta lenta executada";
PHP
echo "<h1>Sobre</h1>" > /var/www/html/sobre.html
# mod_status já vem habilitado no Ubuntu em /server-status (apenas localhost)
a2enmod status >/dev/null
systemctl reload apache2

# ---------- Filebeat ----------
cat > /etc/filebeat/filebeat.yml <<YML
filebeat.config.modules:
  path: \${path.config}/modules.d/*.yml
  reload.enabled: false
setup.kibana:
  host: "http://$KIBANA_HOST:5601"
  username: "elastic"
  password: "$ELASTIC_PASSWORD"
output.elasticsearch:
  hosts: ["http://$ES_HOST:9200"]
  username: "elastic"
  password: "$ELASTIC_PASSWORD"
setup.template.settings:
  index.number_of_replicas: 0   # nó único: sem réplicas (cluster green)
setup.template.overwrite: true
processors:
  - add_host_metadata: ~
YML
cat > /etc/filebeat/modules.d/apache.yml <<YML
- module: apache
  access: {enabled: true}
  error: {enabled: true}
YML
cat > /etc/filebeat/modules.d/mysql.yml <<YML
- module: mysql
  error: {enabled: true, var.paths: ["/var/log/mysql/error.log*"]}
  slowlog: {enabled: true, var.paths: ["/var/log/mysql/mysql-slow.log*"]}
YML
cat > /etc/filebeat/modules.d/system.yml <<YML
- module: system
  syslog: {enabled: true}
  auth: {enabled: true}
YML

# ---------- Metricbeat ----------
cat > /etc/metricbeat/metricbeat.yml <<YML
metricbeat.config.modules:
  path: \${path.config}/modules.d/*.yml
  reload.enabled: false
setup.kibana:
  host: "http://$KIBANA_HOST:5601"
  username: "elastic"
  password: "$ELASTIC_PASSWORD"
output.elasticsearch:
  hosts: ["http://$ES_HOST:9200"]
  username: "elastic"
  password: "$ELASTIC_PASSWORD"
setup.template.settings:
  index.number_of_replicas: 0   # nó único: sem réplicas (cluster green)
setup.template.overwrite: true
processors:
  - add_host_metadata: ~
YML
rm -f /etc/metricbeat/modules.d/*.yml
cat > /etc/metricbeat/modules.d/system.yml <<YML
- module: system
  period: 10s
  metricsets: [cpu, load, memory, network, process, process_summary, socket_summary, filesystem, fsstat, uptime]
  process.include_top_n: {by_cpu: 5, by_memory: 5}
  processes: ['.*']
YML
cat > /etc/metricbeat/modules.d/apache.yml <<YML
- module: apache
  metricsets: [status]
  period: 10s
  hosts: ["http://127.0.0.1"]
YML
cat > /etc/metricbeat/modules.d/mysql.yml <<YML
- module: mysql
  metricsets: [status]
  period: 10s
  hosts: ["tcp(127.0.0.1:3306)/"]
  username: monitor
  password: "$MYSQL_MONITOR_PASSWORD"
YML
chmod 600 /etc/filebeat/filebeat.yml /etc/metricbeat/metricbeat.yml

filebeat test output
metricbeat test output
# Templates, pipelines de ingestão e dashboards prontos no Kibana
filebeat setup -e --pipelines --modules apache,mysql,system --force-enable-module-filesets
filebeat setup -e
metricbeat setup -e
systemctl enable --now filebeat metricbeat
systemctl restart filebeat metricbeat

# ---------- Gerador de tráfego (para ter dados no Kibana) ----------
cat > /usr/local/bin/gerador-trafego.sh <<'GEN'
#!/usr/bin/env bash
PAGES=(/ / / /sobre.html /lento.php /nao-existe /admin /login.php /index.php)
AGENTS=("Mozilla/5.0 (Windows NT 10.0)" "curl/8.5" "Mozilla/5.0 (Macintosh)" "sqlmap/1.8")
while true; do
  p=${PAGES[$RANDOM % ${#PAGES[@]}]}; a=${AGENTS[$RANDOM % ${#AGENTS[@]}]}
  curl -s -o /dev/null -A "$a" "http://127.0.0.1$p"
  sleep $((RANDOM % 4 + 1))
done
GEN
chmod +x /usr/local/bin/gerador-trafego.sh
cat > /etc/systemd/system/gerador-trafego.service <<UNIT
[Unit]
Description=Gera requisicoes HTTP de teste para o lab ELK
After=apache2.service
[Service]
ExecStart=/usr/local/bin/gerador-trafego.sh
Restart=always
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now gerador-trafego
echo "VM3 OK — Apache, MySQL, Filebeat e Metricbeat enviando dados"
