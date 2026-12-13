# Assinatura digital DSA + envio por email (com AES opcional)

Dois programas:

| Arquivo | Quem usa | O que faz |
|---------|----------|-----------|
| `emissor.py`     | voce (quem envia) | gera o par DSA, assina uma mensagem/arquivo, cifra com AES se voce quiser e envia por email |
| `verificador.py` | o colega (quem recebe) | le o anexo do email, decifra (se veio cifrado) e verifica a assinatura com a sua chave publica |

`emissor.py` reaproveita `../AES/cripto_AES.py` para cifrar (modo GCM).
`verificador.py` e **autocontido** (so precisa do `pycryptodome`), porque e ele
que vai para o colega; a decifragem segue o mesmo formato do `cripto_AES.py`.

## Fluxo

```
EMISSOR (A)                                         DESTINATARIO (B)
M ──► SHA-256 ──► DSA(PRa) ──► assinatura
M + assinatura ──► [AES-256-GCM(K), opcional] ──► anexo JSON ──email──► verificador.py
                                                                         │ decifra com K (se cifrado)
PUa, K e verificador.py vao por OUTRO canal (WhatsApp, pessoalmente...)   │ verifica com PUa
                                                                         ▼ VALIDA / INVALIDA
```

- **Assina e depois cifra**: a assinatura fica dentro do criptograma, entao
  quem intercepta o email nao ve nem a mensagem nem a assinatura.
- **Chave publica fora do email**: se ela fosse junto no mesmo email, um
  atacante poderia trocar mensagem, assinatura *e* chave, e tudo "validaria".
  Os dois programas mostram a **impressao digital** (SHA-256) da chave publica
  para voces conferirem de viva voz.
- **Chave AES**: o emissor gera uma nova a cada envio (ou usa `--chave-aes`
  para uma ja combinada) e ela tambem vai por outro canal.

## Formato do anexo (`mensagem_assinada.json`)

Sem cifra:

```json
{ "formato": "dsa-email-v1", "cifrado": false,
  "algoritmo": "DSA / SHA-256 / DSS FIPS 186-3 (assinatura DER)",
  "nome_arquivo": "relatorio.pdf", "mensagem_b64": "...", "assinatura_b64": "..." }
```

Com cifra (o JSON acima, sem `formato`/`cifrado`, vira o texto claro do AES):

```json
{ "formato": "dsa-email-v1", "cifrado": true, "cifra": "AES-256-GCM",
  "dados": "Base64([id modo=5][nonce 16][tag 16][ciphertext])" }
```

A assinatura esta em DER padrao, entao tambem confere no OpenSSL:
`openssl dgst -sha256 -verify dsa_pub.pem -signature m.sig m.txt` -> `Verified OK`.

## Execucao

Use o `venv` da raiz do repositorio (ja tem o `pycryptodome`). Da raiz:

```bash
source venv/bin/activate.fish
cd assinatura_dsa
```

Sem argumentos, `python emissor.py` abre um menu interativo. Por linha de comando:

```bash
# 1. gerar o par (chaves/dsa_priv.pem fica so com voce; dsa_pub.pem vai pro colega)
python emissor.py gerar-chaves            # --bits 3072 para mais seguranca

# 2a. assinar um arquivo e enviar em claro
python emissor.py assinar relatorio.pdf --para colega@exemplo.com

# 2b. assinar e cifrar com AES (a chave AES aparece na tela)
python emissor.py assinar relatorio.pdf --cifrar --para colega@exemplo.com

# 2c. assinar um texto; --simular salva o email em saida/email_simulado.eml sem enviar
python emissor.py assinar --texto "Ola!" --para colega@exemplo.com --simular
```

Sem `--para`, o anexo so e salvo em `saida/mensagem_assinada.json`.

### Senha do email

Gmail e iCloud nao aceitam a senha normal via SMTP; e preciso gerar uma
**senha de app**:

- **iCloud** (`--smtp icloud`, `smtp.mail.me.com:587`): appleid.apple.com ->
  Inicio de sessao e seguranca -> Senhas especificas de app. O remetente deve
  ser o seu endereco do iCloud.
- **Gmail** (`--smtp gmail`, `smtp.gmail.com:587`): precisa de verificacao em
  duas etapas ativa; depois myaccount.google.com/apppasswords.
- Outro provedor: `--smtp host.do.servidor --porta 587` (ou 465).

O servidor SMTP e escolhido pelo dominio do remetente (`@icloud.com`,
`@me.com`, `@gmail.com`...), entao `--smtp` so e necessario para outros
provedores. O programa pergunta o seu email e a senha de app na hora; a senha
nao aparece na tela e nada disso e salvo em disco.

## Teste com um colega

1. `python emissor.py gerar-chaves`
2. Mande ao colega, **por um canal que nao seja o email do teste**:
   `verificador.py` + `chaves/dsa_pub.pem` (e depois a chave AES, se cifrar).
3. Confiram juntos a impressao digital que aparece para os dois.
4. Envie a mensagem: `python emissor.py assinar arquivo --cifrar --para email.do.colega@exemplo.com`
5. O colega baixa o anexo `mensagem_assinada.json` (ou salva o email inteiro
   como `.eml`) e roda:

   ```bash
   pip install pycryptodome        # dentro de um venv, se o Python for do Homebrew
   python verificador.py mensagem_assinada.json --chave-publica dsa_pub.pem --chave-aes <CHAVE>
   ```

   Saida esperada: `ASSINATURA VALIDA` e o arquivo recuperado como
   `verificado_<nome>`. Se o anexo for alterado, ou a chave publica for de
   outra pessoa, a saida e `ASSINATURA INVALIDA` e nada e salvo. Chave AES
   errada da erro ao decifrar (o GCM detecta).

## Testes feitos

- par gerado (`dsa_priv.pem` com permissao 600) e texto assinado sem cifra -> VALIDA
- um byte da mensagem alterado -> INVALIDA
- PDF assinado + cifrado, email simulado (`.eml`) lido direto pelo verificador -> VALIDA, PDF recuperado identico ao original
- chave AES errada -> erro ao decifrar; anexo cifrado sem chave -> erro
- chave publica de outro par -> INVALIDA
- envio SMTP com o `smtplib` simulado (portas 587 STARTTLS e 465 SSL)
- assinatura conferida tambem pelo `openssl dgst -verify` -> `Verified OK`

## Observacoes

- **DSA hoje**: o FIPS 186-5 (2023) retirou o DSA para gerar novas
  assinaturas; o padrao atual e ECDSA/EdDSA. Aqui ele e usado porque a
  atividade pede. Com 2048 bits o `q` tem 224 bits; `--bits 3072` usa q de 256.
- **O nonce `k` do DSA** tem que ser secreto e unico por assinatura: repetir `k`
  em duas assinaturas revela a chave privada (foi o que aconteceu com o PS3).
  O modo `fips-186-3` do PyCryptodome gera um `k` aleatorio novo a cada vez.
- No modo sem cifra, o **nome do arquivo** nao faz parte do que foi assinado (so
  o conteudo); o verificador usa so o nome base para nao gravar fora da pasta.
- A chave privada e salva sem senha (so com permissao 600), por simplicidade.
