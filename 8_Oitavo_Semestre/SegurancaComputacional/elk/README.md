# Lab ELK — Elasticsearch, Kibana, Filebeat e Metricbeat (Lima, Ubuntu 24.04)

## Arquitetura

```
                    Mac (host) — navegador em http://localhost:5601
                                   │ (port-forward automático do Lima)
 ┌──────────────────────── rede Lima "user-v2" 192.168.104.0/24 ────────────────────────┐
 │                                                                                       │
 │  VM1 elk-es (192.168.104.1)     VM2 elk-kibana (192.168.104.3)   VM3 elk-web          │
 │  Elasticsearch 9.5.6 :9200  ◄── Kibana 9.5.6 :5601              Apache 2 + PHP :80    │
 │   - nó único, auth ligada       (usuário kibana_system)         MySQL 8 :3306         │
 │   - heap 1 GB                                                   Filebeat ──┐          │
 │        ▲                                                        Metricbeat ┤          │
 │        └──────────────── logs e métricas (HTTP :9200, usuário elastic) ────┘          │
 └───────────────────────────────────────────────────────────────────────────────────────┘
```

| VM | Nome Lima | CPU/RAM/Disco | Serviço | Arquivos de configuração |
|----|-----------|---------------|---------|--------------------------|
| VM1 | `elk-es` | 2 / 3 GB / 15 GB | Elasticsearch | `/etc/elasticsearch/elasticsearch.yml` |
| VM2 | `elk-kibana` | 2 / 2 GB / 12 GB | Kibana | `/etc/kibana/kibana.yml` |
| VM3 | `elk-web` | 2 / 2 GB / 12 GB | Apache, MySQL, Filebeat, Metricbeat | `/etc/filebeat/`, `/etc/metricbeat/` |

As VMs se encontram pelo nome `lima-<vm>.internal` (DNS da rede user-v2 do Lima).

**O que cada Beat coleta (VM3):**

- **Filebeat** (logs) — módulos `apache` (access, error), `mysql` (error, slowlog), `system` (syslog, auth).
- **Metricbeat** (métricas a cada 10 s) — `system` (CPU, memória, rede, disco, processos), `apache` (`/server-status`), `mysql` (status).

Um serviço `gerador-trafego` faz requisições aleatórias ao site (inclui páginas 404 e o user-agent `sqlmap`) e a página `/lento.php` gera entradas no *slow log* do MySQL.

## Credenciais (somente para o lab — ver `config.env`)

| Uso | Usuário | Senha |
|-----|---------|-------|
| Login no Kibana / Beats | `elastic` | `ElasticLab2026` |
| Kibana → Elasticsearch | `kibana_system` | `KibanaLab2026` |

## Como subir / parar

O jeito mais fácil: **dar dois cliques em `Demonstrar.command`** no Finder. Ele cria ou inicia as VMs, garante a dashboard, roda os testes (`testar.sh`), simula uma varredura com user-agent Nikto, salva as evidências em `evidencias/` e oferece abrir a dashboard e parar as VMs.

Para gravar o vídeo: **`Video.command`** segue o roteiro do `video.md` passo a passo. Cada Enter executa o próximo comando ou abre a página certa do Kibana.

Pelo terminal:

```bash
./up.sh
```

```bash
./down.sh
```

```bash
./start.sh
```

`up.sh` cria as VMs e roda `vm1-elasticsearch.sh`, `vm2-kibana.sh`, `vm3-web-beats.sh`. Depois, `python3 dashboard.py` cria a dashboard.

- Kibana: http://localhost:5601
- Dashboard própria: **Lab ELK - Visão Geral** (`/app/dashboards#/view/lab-elk-visao-geral`)
- Dashboards prontas dos Beats: `[Filebeat Apache] Access and error logs ECS`, `[Filebeat MySQL] Overview ECS`, `[Metricbeat System] Host overview ECS`, `[Metricbeat MySQL] Database Overview`

Comandos úteis para mostrar no vídeo:

```bash
limactl list
```

```bash
limactl shell elk-web sudo systemctl status filebeat metricbeat --no-pager
```

```bash
curl -s -u elastic:ElasticLab2026 'localhost:9200/_cat/indices/.ds-*beat*?v'
```

## Roteiro do vídeo (≈ 6–7 min)

1. **Introdução (0:00–0:40)** — objetivo: centralizar logs e métricas com a Elastic Stack. Mostrar o diagrama acima.
2. **As VMs (0:40–1:30)** — `limactl list`: três VMs Ubuntu na mesma rede `user-v2`. Explicar por que o Lima (VMs locais no Mac, equivalentes às instâncias EC2).
3. **VM1 Elasticsearch (1:30–2:30)** — `limactl shell elk-es`, `cat /etc/elasticsearch/elasticsearch.yml`: `network.host: 0.0.0.0` (aceita conexões das outras VMs), `discovery.type: single-node`, `xpack.security.enabled: true` (exige usuário/senha). `curl -u elastic:... localhost:9200` mostrando versão e `_cluster/health` verde.
4. **VM2 Kibana (2:30–3:10)** — `cat /etc/kibana/kibana.yml`: `elasticsearch.hosts` apontando para a VM1 e o usuário `kibana_system`.
5. **VM3 serviços e Beats (3:10–4:30)** — abrir o site (`curl localhost` na VM3), mostrar o banco `loja` no MySQL. `cat /etc/filebeat/filebeat.yml` (saída para a VM1) e `ls /etc/filebeat/modules.d/*.yml` (apache, mysql, system). Mesma coisa para o Metricbeat. Comentar o `filebeat setup`, que cria templates, pipelines de ingestão e dashboards.
6. **Discover (4:30–5:40)** — data view `filebeat-*`: filtrar `event.dataset : "apache.access"`, abrir um documento e mostrar os campos parseados (`source.address`, `http.response.status_code`, `url.original`, `user_agent.original`). Filtrar `user_agent.original : sqlmap*` (exemplo de detecção de ferramenta de ataque). Trocar para `metricbeat-*` e mostrar `system.cpu`.
7. **Dashboard (5:40–6:40)** — abrir **Lab ELK - Visão Geral**: total de requisições, erros ≥ 400, origem dos logs, status HTTP no tempo, páginas mais acessadas, CPU/memória da VM3 e user-agents. Mostrar o auto-refresh de 10 s. Opcional: mostrar uma dashboard pronta, como a `[Filebeat Apache]`.
8. **Fechamento (6:40–7:00)** — utilidade em segurança: visibilidade centralizada, detecção de varreduras e ataques (404 em massa, sqlmap, falhas de login em `system.auth`).
