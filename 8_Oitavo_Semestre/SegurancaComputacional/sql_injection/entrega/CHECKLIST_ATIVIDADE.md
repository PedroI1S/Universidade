# Checklist da Atividade Prática

**Disciplina:** Segurança Computacional — 8º semestre
**Data da verificação:** 17/11/2026
**Pasta:** `sql_injection/`

Este documento mapeia cada exigência do enunciado para a evidência correspondente.

---

## 1. Requisitos do enunciado

> "Instalar o Kali Linux e realizar tentativas de SQL Injection no Metasploitable/sites
> vulneráveis e utilização de exploits. Gravar um vídeo demonstrando a execução. A nota será
> proporcional à qualidade dos testes realizados (Mínimo 3)."

| # | Requisito | Situação | Evidência / observação |
|---|---|---|---|
| 1 | **Instalar o Kali Linux** | ✅ Atendido | VM `kali` no Lima: Kali Rolling 2026.3, `aarch64`, backend `vz`, 2 vCPU / 4 GiB / 40 GiB. Ver `README.md` §1 e `limactl list`. |
| 2 | **SQL Injection no Metasploitable/sites vulneráveis** | ✅ Atendido | **3 sites distintos** na VM **Metasploitable 2 real**: **DVWA** (UNION), **Mutillidae** (UNION em `user-info.php`) e **TikiWiki** (error-based em `sort_mode`). Ver §3 e `DOCUMENTACAO_TESTES.md`. |
| 3 | **Utilização de exploits** | ✅ Atendido | **vsftpd 2.3.4 backdoor** na Metasploitable 2: `exploit/unix/ftp/vsftpd_234_backdoor`, shell como `root`. Ver `DOCUMENTACAO_EXPLOITS.md` §2 e `evidencias/exploit-metasploitable-vsftpd.txt`. |
| 4 | **Gravar vídeo demonstrando a execução** | ⏳ Pendente (aluno) | Roteiro de **5–8 min** em `ROTEIRO_VIDEO.md`, focado em **mostrar resultados e narrar como foram feitos**. A gravação é uma ação do aluno. |
| 5 | **Mínimo de 3 testes** | ✅ Atendido (com folga) | 3 sites de SQLi + 1 exploit real na Metasploitable + bônus locais (SQLi→RCE e Tomcat). |
| 6 | **Qualidade dos testes** | ✅ Atendido | Cada site tem endpoint, payload, saída, impacto e mitigação; VM real; scripts reproduzíveis; evidências cruas. |

---

## 2. Inventário de evidências

| Arquivo | Conteúdo |
|---|---|
| `evidencias/resumo-metasploitable.txt` | **Resumo principal:** 3 sites SQLi + exploit vsftpd, com payloads e saídas |
| `evidencias/exploit-metasploitable-vsftpd.txt` | Saída do Metasploit: `check`, sessão aberta e `uid=0(root)` |
| `evidencias/testes-sqli.txt` | Fallback local: 3 testes + time-based no DVWA da Kali |
| `evidencias/sqlmap-users-dump.csv` | Dump da tabela `users` (fallback local) |
| `evidencias/exploit-msf.txt` | Exploit do Tomcat local (fallback) |
| `evidencias/sqli-rce.txt` | Bônus SQLi → webshell → RCE (fallback local) |
| `DOCUMENTACAO_TESTES.md` | Análise dos 3 sites de SQLi |
| `DOCUMENTACAO_EXPLOITS.md` | Análise do vsftpd e dos bônus |
| `ROTEIRO_VIDEO.md` | Roteiro do vídeo de 5–8 min |

> Os arquivos de fallback local continuam válidos e podem ser citados como trabalho extra,
> mas a evidência principal da atividade é a da **VM Metasploitable 2 real**.

---

## 3. Testes realizados (resumo)

| # | Site / alvo | Tipo | Resultado esperado |
|---|---|---|---|
| 1 | **DVWA** (`/dvwa/vulnerabilities/sqli/`) | UNION-based | 5 usuários e hashes MD5; `admin` = `password` |
| 2 | **Mutillidae** (`user-info.php`) | UNION-based | Contas da tabela `owasp10.accounts` (usuário/senha/assinatura) |
| 3 | **TikiWiki** (`tiki-listpages.php`) | Error-based | Erro SQL + credenciais do banco (`dbuser`/`dbpass`) |
| 4 | **vsftpd 2.3.4** (`192.168.5.2:2121`) | Exploit (Metasploit) | Shell remota como `root` (`uid=0(root)`) |
| 5 | DVWA local (fallback) | 3 técnicas + time-based | UNION, sqlmap, boolean-blind, time-based |
| 6 | DVWA local (bônus) | SQLi → webshell → RCE | Comandos como `www-data` |
| 7 | Tomcat local (fallback) | Exploit | Sessão de shell (`uid=0(root)` no lab) |

---

## 4. Pontos fortes

- **Três sites distintos** na **VM Metasploitable 2 real**, não apenas três payloads no mesmo
  alvo.
- **Cadeia de impacto completa:** SQLi → vazamento de credenciais; SQLi error-based →
  credenciais do banco; backdoor → shell de root.
- **Ambiente realista:** Kali no Lima + Metasploitable 2 x86 em QEMU no Apple Silicon, com
  port forwarding documentado.
- **Reprodutibilidade:** scripts de preparação, execução e coleta; evidências cruas.
- **Postura defensiva:** cada teste documenta impacto e mitigações (prepared statements,
  menor privilégio, erros não expostos, atualização de serviços).
- **Vídeo curto e objetivo:** 5–8 min, mostrando resultados e narrando como foram obtidos.

---

## 5. Pendências e observações

1. **Vídeo** — única pendência real. Use `ROTEIRO_VIDEO.md`; gravação pelo aluno
   (QuickTime ou `Cmd+Shift+5`). Duração alvo: **6–7 min** (limite 8).
2. **Desempenho da VM** — a Metasploitable 2 é x86 e roda por emulação no Apple Silicon; o
   boot pode levar 1–3 min e as páginas são mais lentas. Para o vídeo, as abas podem ser
   preparadas antes da gravação.
3. **TikiWiki** — o vetor é **error-based** (vazamento de credenciais do banco), não um
   `UNION` clássico. Isso é uma técnica de SQLi válida e está documentado; se a versão
   instalada estiver corrigida, use `/tikiwiki-old/` ou cite o módulo
   `auxiliary/admin/tikiwiki/tikidblib`.
4. **Fallback local** — se o QEMU falhar, o laboratório DVWA/Tomcat dentro da Kali continua
   funcional; porém o vídeo deve priorizar a VM real e os 3 sites.
5. **Credenciais padrão** — `msfadmin:msfadmin` (SSH) e `admin:password` (DVWA) são
   intencionais no Metasploitable 2; não use este laboratório em rede pública.

---

## 6. Veredito

**A pasta atende aos requisitos técnicos da atividade**: Kali instalado, **3 sites
vulneráveis distintos** com SQL Injection documentada, **exploit real** (vsftpd 2.3.4) com
shell de root comprovada por evidência, e documentação/roteiro completos. A única pendência
é a **gravação do vídeo**, que é uma ação do aluno.

---

## 7. Antes de gravar o vídeo

No macOS, na pasta `sql_injection/`:

```bash
# 1. VM Metasploitable no ar
bash scripts/iniciar_metasploitable.sh

# 2. Kali no ar
limactl list

# 3. Alvos respondendo (host)
for p in dvwa/login.php mutillidae/index.php tikiwiki/tiki-listpages.php; do
  printf '%-35s HTTP %s\n' "$p" \
    "$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8081/$p)"
done
nc -vz 127.0.0.1 2121

# 4. Evidências atualizadas
bash scripts/coletar_resultados.sh
```

Se algo estiver parado:

```bash
bash scripts/parar_metasploitable.sh
bash scripts/iniciar_metasploitable.sh
```

Se o Metasploit não estiver instalado na Kali:

```bash
limactl shell kali sudo apt-get update
limactl shell kali sudo apt-get install -y metasploit-framework
```

Depois, siga `ROTEIRO_VIDEO.md` bloco a bloco.
