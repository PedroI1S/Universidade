# AES em Python (128/256 bits, todos os modos)

`cripto_AES.py` e a evolucao de `cripto_DES.py` (atividade anterior): mesma
estrutura de menu, geracao de chave e esteganografia em PDF, trocando DES-ECB
por AES com chave de 128 ou 256 bits e suporte aos modos **ECB, CBC, CFB,
OFB, CTR e GCM**. Usa `Crypto.Cipher.AES` do PyCryptodome.

## Requisitos

```bash
python3 -m pip install pycryptodome
```

## Formato do criptograma

Cada chamada de `criptografar_bytes()` gera um IV/nonce novo e
pseudoaleatorio (`secrets`/`get_random_bytes`, via PyCryptodome) e o
pre-pendura ao inicio dos dados, junto com um byte que identifica o modo
usado. Tudo isso e depois codificado em Base64:

```
Base64( [1 byte: id do modo] [IV ou nonce, se o modo usar] [tag, so no GCM] [ciphertext] )
```

| Modo | id | Tamanho do IV/nonce | Tag (GCM) | Padding |
|------|----|----------------------|-----------|---------|
| ECB  | 0  | -                    | nao       | PKCS7   |
| CBC  | 1  | 16 bytes             | nao       | PKCS7   |
| CFB  | 2  | 16 bytes             | nao       | nao (stream) |
| OFB  | 3  | 16 bytes             | nao       | nao (stream) |
| CTR  | 4  | 8 bytes (nonce)      | nao       | nao (stream) |
| GCM  | 5  | 16 bytes (nonce)     | 16 bytes  | nao (stream) |

Guardar o id do modo no proprio criptograma evita que quem for
descriptografar precise lembrar/informar qual modo foi usado -- so a chave e
necessaria em `descriptografar_bytes()`.

Isso satisfaz o requisito de que, nos modos CBC/CFB/OFB/CTR (e GCM), o
IV/nonce nunca e reaproveitado entre criptografias e vai sempre no inicio da
mensagem cifrada.

## Uso pelo menu

```bash
python3 cripto_AES.py
```

O menu oferece: gerar chave (128 ou 256 bits) e escolher o modo antes de
criptografar um TXT, descriptografar um TXT, esconder uma mensagem em PDF e
extrair uma mensagem escondida de um PDF.

## Uso como modulo

```python
from cripto_AES import gerar_chave, criptografar_bytes, descriptografar_bytes

chave = gerar_chave(256)                       # ou gerar_chave(128)
cifrado = criptografar_bytes(b"mensagem", chave, "GCM")
original = descriptografar_bytes(cifrado, chave)
assert original == b"mensagem"
```

Esteganografia em PDF (mesma ideia da atividade de DES, o PDF continua
abrindo normalmente pois os bytes extras ficam depois do `%%EOF`):

```python
from cripto_AES import ocultar_em_pdf, extrair_de_pdf

ocultar_em_pdf("capa.pdf", b"texto secreto", "saida.pdf", chave, "CTR")
mensagem = extrair_de_pdf("saida.pdf", chave)
```

## Sobre os modos (resumo para a atividade)

- **ECB** -- cada bloco de 16 bytes e cifrado de forma independente. Blocos
  iguais no texto claro geram blocos iguais no ciphertext, o que vaza padroes
  (o classico exemplo e a imagem do pinguim do ECB). Nao deve ser usado como
  modo de confidencialidade "de verdade"; esta aqui por completude e valor
  didatico/historico.
- **CBC** -- cada bloco e XOR-ado com o ciphertext do bloco anterior antes de
  cifrar (o primeiro bloco usa o IV). Precisa de IV aleatorio e imprevisivel;
  e serial (nao paralelizavel) e vulneravel a oraculos de padding se a
  aplicacao expuser erros de padding.
- **CFB** -- transforma o cifrador de bloco num cifrador de fluxo
  realimentando o proprio ciphertext. Nao precisa de padding, mas tambem e
  serial e sensivel a reuso/previsibilidade de IV.
- **OFB** -- parecido com CFB, mas a realimentacao e sobre a saida do
  cifrador (nao sobre o ciphertext), gerando um keystream independente do
  texto. Serial na geracao do keystream; reuso do mesmo IV com a mesma chave
  quebra a confidencialidade (XOR de dois keystreams iguais cancela e vaza a
  relacao entre os textos claros).
- **CTR** -- cifra um contador incremental (nonce + contador) para gerar o
  keystream; e paralelizavel e por isso costuma ser o modo "so
  confidencialidade" mais eficiente. Exige que o par (chave, nonce) nunca se
  repita.
- **GCM** -- CTR mode como cifrador de fluxo, mais autenticacao via GHASH
  (Wegman-Carter): fornece confidencialidade **e** integridade/autenticidade
  em uma unica operacao (AEAD). E o unico modo aqui que detecta adulteracao
  do ciphertext (`descriptografar_bytes` levanta erro se a tag nao bate). Por
  isso e o modo recomendado por padrao em aplicacoes novas.

Leituras usadas na atividade:

- https://stackoverflow.com/questions/1220751/how-to-choose-an-aes-encryption-mode-cbc-ecb-ctr-ocb-cfb
- https://web.cs.ucdavis.edu/~rogaway/papers/modes.pdf

AES e mantido aqui para fins academicos, assim como o DES da atividade
anterior; para uso real, prefira GCM (ou outro modo AEAD) sempre que possivel.
