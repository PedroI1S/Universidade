# DES em Python

`cripto_DES.py` e uma implementacao independente da implementacao didatica
existente em `cripto.py`. Ela usa `Crypto.Cipher.DES` do PyCryptodome, com
DES-ECB e padding PKCS#7, e grava os dados cifrados em Base64. As tabelas
internas do DES sao mantidas pela biblioteca.

## Requisitos

Python 3.9 ou superior e a biblioteca PyCryptodome:

```bash
python3 -m pip install pycryptodome
```

## Uso pelo menu

Execute:

```bash
python3 cripto_DES.py
```

O menu oferece as opcoes de gerar chave, criptografar e descriptografar TXT,
esconder uma mensagem em PDF e extrair uma mensagem de PDF.

## Gerar chave

Escolha `1` no menu e guarde a chave exibida. Ela possui 8 bytes, codificados
em Base64, e e
necessaria para descriptografar.

## Arquivos TXT

Escolha `2` no menu para criptografar e `3` para descriptografar.

Na criptografia, o arquivo de saida contem Base64. Na descriptografia, ele
volta a conter os bytes originais.

## Esteganografia em PDF

O PDF e usado como arquivo-capa. A mensagem e criptografada e anexada depois
do marcador `%%EOF`, em uma area extra do arquivo. Leitores de PDF continuam
exibindo o documento normalmente, pois essa area nao pertence ao conteudo
visual da pagina.

Para esconder o texto de `mensagem.txt` dentro de `capa.pdf`:

Escolha `4` no menu e informe `mensagem.txt`, `capa.pdf` e
`saida_oculta.pdf`.

Para recuperar a mensagem:

Escolha `5` no menu e informe `saida_oculta.pdf` e
`mensagem_recuperada.txt`.

As funcoes `ocultar_em_pdf()` e `extrair_de_pdf()` preservam os bytes
originais do PDF e usam marcadores binarios proprios para localizar a
mensagem. Editar ou reprocessar o PDF em outro programa pode remover os
bytes extras e destruir a mensagem escondida.

## Uso como modulo

```python
from cripto_DES import (
    descriptografar_bytes,
    gerar_chave,
    criptografar_bytes,
    extrair_de_pdf,
    ocultar_em_pdf,
)

chave = gerar_chave()
cifrado = criptografar_bytes("Mensagem".encode(), chave)
original = descriptografar_bytes(cifrado, chave).decode()
```

Exemplo de esteganografia:

```python
ocultar_em_pdf("capa.pdf", b"texto secreto".encode(), "saida.pdf", chave)
mensagem = extrair_de_pdf("saida.pdf", chave)
```

DES e mantido aqui para fins academicos. Para aplicacoes reais, use um
algoritmo moderno com autenticacao, como AES-GCM.
