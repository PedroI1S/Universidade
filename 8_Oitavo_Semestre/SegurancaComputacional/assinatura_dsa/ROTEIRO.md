# Roteiro do video - 3 minutos

## Antes de gravar (fora do video)

Abra um terminal **novo** e rode uma linha de cada vez:

```fish
cd ~/Documents/8_Semestre/SegurancaComputacional/assinatura_dsa
```

```fish
source ../venv/bin/activate.fish
```

```fish
python preparar_demo.py
```

O `preparar_demo.py` cria o `recado.txt` (a mensagem da demo) e uma chave
publica de "outra pessoa", usada para mostrar uma verificacao falhando.

Tenha em maos a **senha de app do iCloud** (copiada, para colar quando pedir).
Na tela: editor com `emissor.py` e `verificador.py` em abas, terminal ao lado.

> Nao rode `gerar-chaves --sobrescrever` no video: se o colega ja tem a sua
> chave publica, ela deixaria de valer.

---

## Os 3 comandos da demo

Troque so o email do colega no comando 1. Nao use `<` nem `>`: no fish eles
redirecionam arquivos.

```fish
python emissor.py assinar recado.txt --cifrar --para EMAIL_DO_COLEGA@exemplo.com
```

O programa pergunta seu email (digite) e a senha de app (cole; ela nao aparece).

```fish
python verificador.py saida/mensagem_assinada.json -p chaves/dsa_pub.pem -k saida/chave_aes.txt
```

```fish
python verificador.py saida/mensagem_assinada.json -p saida/outra_pessoa_pub.pem -k saida/chave_aes.txt
```

---

## 0:00 - 0:15 | Abertura

> "Nesta atividade fiz dois programas: o `emissor.py`, que gera um par de chaves
> DSA, assina uma mensagem ou arquivo, cifra com AES se eu quiser e manda por
> email; e o `verificador.py`, que vai para o destinatario, decifra e confere a
> assinatura."

## 0:15 - 0:40 | Chaves (mostrar `emissor.py`, funcao `gerar_chaves`)

> "As chaves sao geradas com `DSA.generate` do PyCryptodome, 2048 bits. A
> privada fica so comigo; a publica e o que eu passo para o colega."

> "A chave publica nao vai no mesmo email da mensagem. Se fosse, um atacante
> poderia trocar a mensagem, a assinatura e a chave juntas, e tudo validaria.
> Por isso mandei a chave e o verificador por outro canal, pelo WhatsApp."

## 0:40 - 1:20 | Assinar, cifrar e enviar (mostrar `assinar` e `montar_pacote`)

> "Para assinar, calculo o SHA-256 da mensagem e assino com DSA usando a chave
> privada. O `montar_pacote` junta mensagem e assinatura num JSON e, se eu
> escolher cifrar, esse JSON inteiro e cifrado com AES-256-GCM, reaproveitando o
> codigo da atividade de AES. Primeiro assino, depois cifro: quem interceptar o
> email nao ve nem a mensagem nem a assinatura."

**Comando 1.** Enquanto roda:

> "O servidor de email e escolhido pelo meu endereco, no caso o iCloud, e a
> senha de app nao aparece nem fica salva. Ele mostra a impressao digital da
> minha chave publica, que eu confiro com o colega, e gera a chave AES, que
> tambem vai por outro canal."

*(opcional, 3 s: mostrar o email chegando com o anexo `mensagem_assinada.json`)*

## 1:20 - 2:10 | Verificar (mostrar `verificador.py`, `decifrar_aes_gcm` e `assinatura_valida`)

> "Do lado de quem recebe, o verificador le o anexo, ou o email inteiro salvo
> como `.eml`. Se estiver cifrado, decifra com a chave AES; o GCM ja recusa se a
> chave estiver errada ou se alguem mexeu no anexo. Depois recalcula o SHA-256
> da mensagem e confere a assinatura com a chave publica do emissor. Esse arquivo
> e independente: o colega so precisa dele e do PyCryptodome."

**Comando 2.**

> "Assinatura valida: a mensagem veio de mim e nao foi alterada. Ele recupera o
> arquivo e mostra o conteudo."

## 2:10 - 2:40 | Mostrar falhando

**Comando 3** (mesmo comando, so muda a chave publica).

> "Com a chave publica de outra pessoa, a assinatura e invalida e o arquivo nem
> e salvo. O mesmo acontece se um unico byte da mensagem for alterado."

## 2:40 - 3:00 | Fechamento

> "Resumindo: o DSA garante autenticidade e integridade, e o AES opcional garante
> sigilo. Uma observacao: o DSA saiu do padrao FIPS 186-5 em 2023, hoje se
> prefere ECDSA ou Ed25519; usei DSA porque era o pedido. E o numero aleatorio
> `k` de cada assinatura nunca pode se repetir, senao a chave privada vaza, como
> aconteceu com o PlayStation 3."

---

## Plano B (sem internet ou sem a senha na hora)

No comando 1, acrescente `--simular` no fim: o email e montado igual, mas salvo
em `saida/email_simulado.eml` em vez de enviado (ele ainda pergunta seu email,
mas nao a senha). Os comandos 2 e 3 continuam iguais.
