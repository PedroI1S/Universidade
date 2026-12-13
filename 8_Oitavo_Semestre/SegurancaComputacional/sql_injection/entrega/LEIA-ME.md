# Entrega — Atividade de SQL Injection

**Disciplina:** Segurança Computacional — 8º semestre
**Atividade:** instalar o Kali Linux, realizar **3 testes de SQL Injection** em sites
vulneráveis distintos, **usar um exploit** e gravar um **vídeo de 5–8 min**.

## O que foi feito

- **3 sites com SQL Injection** na VM Metasploitable 2 (atacada a partir da Kali Linux):
  - **DVWA** — UNION-based: vaza usuários e hashes MD5.
  - **Mutillidae** — UNION-based: vaza usuários e senhas do banco `owasp10`.
  - **TikiWiki** — error-based: a mensagem de erro expõe a query e o usuário do banco.
- **1 exploit**: backdoor do **vsftpd 2.3.4** → shell de **root** na Metasploitable.

## Arquivos desta pasta

| Arquivo | O que é |
|---|---|
| `README.md` | Como montar e rodar o laboratório (arquitetura, portas, passo a passo) |
| `DOCUMENTACAO_TESTES.md` | Write-up dos 3 testes de SQL Injection (payload e causa de cada um) |
| `DOCUMENTACAO_EXPLOITS.md` | Write-up do exploit vsftpd e dos bônus |
| `CHECKLIST_ATIVIDADE.md` | Conferência requisito por requisito |
| `video.md` | Roteiro curto do vídeo (5 min), com a fala de cada passo |
| `ROTEIRO_VIDEO.md` | Roteiro longo do vídeo, com os detalhes de cada payload |
| `Video.command` | Roteiro interativo: cada Enter abre o site / roda o comando do próximo passo |
| `scripts/` | Scripts do laboratório (preparar/subir a VM, rodar os testes, exploit) |
| `evidencias/` | Saídas capturadas dos testes e do exploit |

## Vídeo

Grave com o `Video.command` seguindo o `video.md` e salve o arquivo (`.mp4` ou `.mov`)
**nesta pasta** antes de enviar.

## Observação

A VM Metasploitable 2 (~4,4 GB) **não** está incluída aqui por tamanho. Para rodar o
laboratório, gere-a com `bash scripts/preparar_metasploitable.sh` (baixa ~825 MB e converte).
