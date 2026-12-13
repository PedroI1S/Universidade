# Roteiro do vídeo — Lab ELK (5 min)

**Como usar:** rode o `Video.command`. Cada Enter mostra um número na tela (`↵ [5]`). Aqui está o que falar em cada número.

```bash
~/Documents/8_Semestre/SegurancaComputacional/elk/Video.command
```

**Antes de gravar:**
- Deixe o navegador logado no Kibana (`elastic` / `ElasticLab2026`).
- Espere aparecer "Comece a gravar e aperte Enter".

---

## 1. Arquitetura (~40 s)

**⏎ 1** — aparece o diagrama.
> "Montei um ambiente de monitoramento com a Elastic Stack em três VMs Ubuntu. A VM1 tem o Elasticsearch, que armazena os dados. A VM2 tem o Kibana, que mostra os dados. A VM3 é o servidor monitorado, com Apache e MySQL. Nela, o Filebeat envia os logs e o Metricbeat envia as métricas para o Elasticsearch."

## 2. As VMs (~20 s)

**⏎ 2** — tela "As VMs". *(não fala nada, aperte de novo)*

**⏎ 3** — aparece a lista das VMs.
> "As VMs rodam localmente no Lima, no lugar da AWS. As três estão ligadas e na mesma rede virtual."

## 3. Elasticsearch (~45 s)

**⏎ 4** — tela "VM1". *(aperte de novo)*

**⏎ 5** — aparece o `elasticsearch.yml`.
> "Na configuração do Elasticsearch, o `network.host 0.0.0.0` libera conexões das outras VMs. O `single-node` define um cluster com um nó só. E o `security.enabled` exige usuário e senha."

**⏎ 6** — aparece `"status" : "green"`.
> "O cluster está saudável."

**⏎ 7** — aparece `401 Unauthorized`.
> "Sem senha, o acesso é bloqueado."

## 4. Kibana (~20 s)

**⏎ 8** — tela "VM2". *(aperte de novo)*

**⏎ 9** — aparece o `kibana.yml`.
> "O Kibana escuta na porta 5601 e se conecta ao Elasticsearch da VM1 com o usuário `kibana_system`."

## 5. VM3 e Beats (~50 s)

**⏎ 10** — tela "VM3". *(aperte de novo)*

**⏎ 11** — aparece a página da loja.
> "Na VM3, o Apache serve um site PHP que consulta o banco MySQL."

**⏎ 12** — aparece o `output.elasticsearch`.
> "O Filebeat envia os dados para o Elasticsearch da VM1, com autenticação."

**⏎ 13** — aparecem os módulos ativos.
> "No Filebeat ativei os módulos Apache, MySQL e System, que coletam logs de acesso, de erro, do banco e de login. No Metricbeat, os mesmos três coletam CPU, memória e o status do Apache e do MySQL."

**⏎ 14** — aparecem os índices com milhares de documentos.
> "Os dados já estão chegando: milhares de eventos de log e de métricas. Um script gera tráfego no site, incluindo ataques simulados."

## 6. Discover (~60 s)

**⏎ 15** — tela "Discover". *(aperte de novo)*

**⏎ 16** — o navegador abre os acessos ao Apache.
> "No Discover estão os logs de acesso do Apache. Cada linha virou campos: a URL, o código de resposta e o navegador."

**⏎ 17** — abre a busca por sqlmap.
> "Com uma busca, encontro as requisições do sqlmap, uma ferramenta de SQL injection. É assim que se investiga um ataque."

**⏎ 18** — abre as métricas de CPU.
> "E aqui estão as métricas do Metricbeat, uma a cada 10 segundos."

## 7. Dashboard (~50 s)

**⏎ 19** — tela "Dashboard". *(aperte de novo)*

**⏎ 20** — o navegador abre a dashboard.
> "Criei esta dashboard. Ela mostra o total de requisições, os erros, a origem dos logs, os códigos HTTP no tempo, as páginas mais acessadas, a CPU e a memória da VM3 e os user-agents, onde aparece o sqlmap."

**⏎ 21** — o terminal envia 30 requisições do Nikto. **Volte para o navegador.**
> "Agora vou simular uma varredura com o Nikto. A dashboard se atualiza a cada 10 segundos… e os números sobem."

## 8. Conclusão (~20 s)

**⏎ 22** — aparece o resumo.
> "Resumindo: o Elasticsearch armazena, o Kibana visualiza e os Beats coletam. Para segurança, isso centraliza os logs e deixa os ataques visíveis em tempo real. Obrigado."

**⏎ 23** — fim. Pare a gravação.

---

**Depois:** desligue o lab com `./down.sh`.
