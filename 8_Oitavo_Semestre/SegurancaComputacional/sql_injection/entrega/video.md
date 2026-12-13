# Roteiro do vídeo — SQL Injection (5 min)

**Como usar:** rode o `Video.command`. Cada Enter mostra um número na tela (`↵ [5]`). Aqui está o que falar em cada número. (O roteiro longo, com os detalhes de cada payload, está em `ROTEIRO_VIDEO.md`.)

```bash
~/Documents/8_Semestre/SegurancaComputacional/sql_injection/Video.command
```

**Antes de gravar:**
- O script liga a Kali e a Metasploitable e espera os alvos responderem.
- Ele abre o login do DVWA. Entre com `admin` / `password` e ponha **DVWA Security = low**.
- Espere aparecer "Comece a gravar e aperte Enter".

---

## 1. O laboratório (~35 s)

**⏎ 1** — aparece o diagrama.
> "Nesta atividade eu uso uma VM Kali Linux atacando uma VM Metasploitable 2, que roda no QEMU aqui no Mac. A Metasploitable tem três sites vulneráveis e um serviço FTP com backdoor. Vou mostrar três testes de SQL Injection, em sites diferentes, e um exploit."

## 2. Lab no ar (~20 s)

**⏎ 2** — tela "Lab no ar". *(aperte de novo)*

**⏎ 3** — aparece a Kali ligada e os três sites com HTTP 200.
> "A Kali está ligada e os três alvos estão no ar."

## 3. Site 1 — DVWA (~70 s)

**⏎ 4** — tela "Site 1" com o payload. *(aperte de novo)*

**⏎ 5** — o navegador abre o DVWA já com o ataque.
> "O primeiro site é o DVWA. O campo `id` entra direto na consulta SQL. O payload fecha a aspa, faz um `UNION SELECT` de duas colunas com usuário e senha, e comenta o resto. A aplicação devolve a tabela de usuários inteira, com os hashes MD5. O `5f4dcc...` é a senha 'password'. A causa é concatenar a entrada no SQL; a correção é usar prepared statements."

## 4. Site 2 — Mutillidae (~60 s)

**⏎ 6** — tela "Site 2" com o payload. *(aperte de novo)*

**⏎ 7** — o navegador abre o Mutillidae já com o ataque.
> "O segundo site é o Mutillidae. A consulta tem cinco colunas, então o `UNION SELECT` completa as cinco; a segunda aparece na tela. Uso `concat` para juntar usuário e senha num campo só. O resultado mostra as credenciais do banco `owasp10`, por exemplo `admin` e `adminpass`. Mesma causa, mesma correção: parametrizar a consulta."

## 5. Site 3 — TikiWiki (~60 s)

**⏎ 8** — tela "Site 3". *(aperte de novo)*

**⏎ 9** — o navegador abre o TikiWiki com a aspa. **Role a página.**
> "O terceiro site é o TikiWiki. Mandando uma aspa simples no parâmetro de busca, a aplicação gera um erro de SQL e mostra o stack trace com o usuário e a senha do banco MySQL. Esse é um SQL Injection do tipo error-based: o vazamento vem da mensagem de erro. A correção é não exibir os erros do banco e restringir o usuário do banco."

## 6. Exploit — vsftpd 2.3.4 (~70 s)

**⏎ 10** — tela "Exploit". *(aperte de novo)*

**⏎ 11** — roda o exploit na Kali (com Metasploit). **Espere a sessão abrir.**
> "Além do SQL Injection, a atividade pede um exploit. O alvo é o vsftpd 2.3.4, que tem um backdoor: um usuário terminado em carinha feliz abre uma shell como root na porta 6200. O exploit dispara isso e abre a sessão. O `uid=0(root)` confirma o acesso total. A correção é atualizar o vsftpd e não rodar serviços como root."

> Se a Kali não estiver acessível, o `Video.command` cai automaticamente para o mesmo backdoor via `nc` (também mostra `uid=0(root)`); a narração acima continua valendo.

## 7. Conclusão (~25 s)

**⏎ 12** — aparece o resumo.
> "Resumindo: três sites diferentes com SQL Injection — DVWA, Mutillidae e TikiWiki — e um exploit de vsftpd com shell de root. As causas são entrada concatenada no SQL e serviço desatualizado. As correções são prepared statements, menor privilégio, não expor erros e manter os serviços atualizados. Tudo foi feito em ambiente local e autorizado. Obrigado."

**⏎ 13** — fim. Pare a gravação.

---

**Depois:** `bash scripts/parar_metasploitable.sh && limactl stop kali`.
