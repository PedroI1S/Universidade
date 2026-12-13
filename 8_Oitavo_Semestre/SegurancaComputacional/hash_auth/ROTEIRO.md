# Roteiro de apresentacao - 3 minutos

Antes de comecar: figura `MessageAuth.jpg.pdf` visivel e o comando ja digitado
no terminal (so dar Enter). O `..` do caminho depende da pasta atual:

```bash
cd ~/Documents/8_Semestre/SegurancaComputacional
venv/bin/python hash_auth/autenticacao_hash.py
```

---

## 0:00 - 0:20 | Abertura (o que foi pedido)

> "A atividade era implementar as seis formas de autenticacao de mensagem da
> figura. Sao seis combinacoes de hash com cifra simetrica, assinatura digital
> e segredo compartilhado. Fiz tudo num unico arquivo, o `autenticacao_hash.py`,
> reaproveitando o AES e as chaves RSA das atividades anteriores."

## 0:20 - 0:50 | Como o codigo esta organizado

> "A ideia central: cada esquema tem duas funcoes, uma do lado do remetente A e
> outra do lado do destinatario B. `origem_a()` monta o pacote, `destino_a()`
> recebe, recalcula o hash e compara. Se bater, devolve a mensagem; se nao
> bater, levanta `FalhaAutenticacao`. Isso se repete de `a` ate `f`."

> "As pecas da figura viraram funcoes com o mesmo nome do desenho: `H` e o
> SHA-256; `E_sim`/`D_sim` chamam direto o AES da atividade passada, em modo
> CBC; `E_priv`/`D_pub` sao o RSA com as chaves que eu ja tinha gerado; e o
> `Compare` da figura e uma comparacao em tempo constante."

*(mostrar rapidamente o bloco de funcoes `H`, `E_sim`, `E_priv` no editor)*

## 0:50 - 2:00 | Rodar a demo e explicar os seis

Dar Enter no comando. Enquanto a saida aparece:

> "O programa cria a mensagem M, a chave AES K, o segredo S e carrega o par RSA.
> Ai roda os seis esquemas em sequencia."

Apontando na tela, dois de cada vez:

- **(a) e (b)** - "Os dois usam so a chave simetrica. No (a) eu concateno a
  mensagem com o hash dela e cifro tudo: da sigilo e autenticacao. No (b)
  a mensagem vai em claro e so o hash e cifrado: nao tem sigilo, so
  autenticacao, porque so quem tem K consegue produzir aquele hash cifrado."

- **(c) e (d)** - "Aqui entra a assinatura digital: o hash e cifrado com a chave
  privada de A. Qualquer um verifica com a chave publica, entao A nao pode negar
  que enviou. O (d) e o (c) com uma camada de AES por cima, para ter tambem
  sigilo."

- **(e) e (f)** - "Esses nao usam cifra para autenticar: A concatena um segredo S
  na mensagem e manda o hash disso. O S nunca trafega, entao so quem conhece o
  segredo consegue gerar o hash certo. O (f) e o mesmo, cifrado com AES."

## 2:00 - 2:40 | O teste que mostra que funciona

> "Para cada esquema eu faco dois testes. Primeiro B recebe o pacote intacto:
> a saida diz AUTENTICA e ele recupera a mensagem original. Depois eu simulo um
> atacante no meio do caminho, que altera um unico byte do pacote, e mando esse
> pacote adulterado para o mesmo B: nos seis casos a saida e REJEITADA."

> "O motivo da rejeicao muda conforme o esquema: nos de hash o hash recalculado
> nao confere; nos cifrados, as vezes nem o AES decifra direito. As duas coisas
> caem na mesma excecao, porque para B o efeito e o mesmo: a mensagem nao e
> confiavel."

Apontar a ultima linha: *"todos os esquemas se comportaram como esperado"*.

## 2:40 - 3:00 | Fechamento

> "Resumindo as diferencas: (a), (d) e (f) dao sigilo; (b), (c) e (e) so
> autenticam. E so (c) e (d) dao nao-repudio, porque usam a chave privada.
> Duas observacoes: usei AES-CBC de proposito, porque o GCM ja autenticaria
> sozinho e o hash perderia a funcao na demonstracao; e o esquema (e), na
> pratica, hoje seria feito com HMAC no lugar do hash concatenado com o
> segredo."

---

## Se perguntarem

- **Por que o pacote do (b) tem 2 bytes a mais?** O hash cifrado tem tamanho
  variavel (Base64 com IV), entao guardo o tamanho no fim para B separar M.
- **Por que nao usou `pkcs1_15.verify`?** Para deixar o passo `D` visivel como
  na figura: aplico a chave publica, extraio o hash e comparo eu mesmo.
- **De onde vem o AES?** `../AES/cripto_AES.py`, importado, sem copiar codigo.
- **E as chaves RSA?** `../crypto_rsa_ec/keys/`, as mesmas da atividade de RSA/EC.
