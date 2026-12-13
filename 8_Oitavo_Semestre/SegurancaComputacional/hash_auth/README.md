# Autenticacao de mensagens com hash (esquemas a-f)

`autenticacao_hash.py` implementa os seis esquemas da figura
`MessageAuth.jpg.pdf`. Cada esquema tem uma funcao `origem_X()` (lado A, monta o
pacote) e `destino_X()` (lado B, recalcula e compara). `destino_X()` devolve `M`
se a mensagem for autentica e levanta `FalhaAutenticacao` caso contrario.

## Reaproveitamento das atividades anteriores

| Elemento da figura | Implementacao |
|--------------------|---------------|
| `H`                | SHA-256 (PyCryptodome) |
| `E(K,.)` / `D(K,.)`| `criptografar_bytes` / `descriptografar_bytes` de `../AES/cripto_AES.py`, AES-256-**CBC** |
| `PRa` / `PUa`      | par RSA 2048 de `../crypto_rsa_ec/keys/python_rsa_*.pem` (se nao existir, gera em `keys/`) |
| `E(PRa, H(M))`     | RSA com chave privada sobre o hash, preenchimento PKCS#1 v1.5 |
| `D(PUa, .)`        | RSA com chave publica (`s^e mod n`) e extracao estrita do hash |
| `S`                | 32 bytes aleatorios (`secrets`) |
| `Compare`          | `hmac.compare_digest` (tempo constante) |

O modo AES escolhido foi CBC e nao GCM de proposito: o GCM ja autentica sozinho,
o que esconderia o papel do hash nos esquemas.

## Esquemas

| | Pacote enviado | Confidencialidade | Autenticacao via |
|-|----------------|-------------------|------------------|
| a | `E(K, [M ‖ H(M)])`          | sim | K |
| b | `M ‖ E(K, H(M))`            | nao | K |
| c | `M ‖ E(PRa, H(M))`          | nao | assinatura digital (PRa) |
| d | `E(K, [M ‖ E(PRa, H(M))])`  | sim | assinatura digital + K |
| e | `M ‖ H(M ‖ S)`              | nao | segredo S (nao trafega) |
| f | `E(K, [M ‖ H(M ‖ S)])`      | sim | segredo S + K |

## Execucao

O Python do Homebrew bloqueia `pip install` global (PEP 668), entao use o
`venv` que ja existe na raiz do repositorio (ele ja tem o `pycryptodome`).
Atencao a pasta de onde o comando e executado:

Da raiz do repositorio (`SegurancaComputacional/`):

```bash
venv/bin/python hash_auth/autenticacao_hash.py
```

De dentro de `hash_auth/`:

```bash
../venv/bin/python autenticacao_hash.py
../venv/bin/python autenticacao_hash.py "outra mensagem"
```

Ativando o venv, a partir da raiz (fish: `activate.fish`; bash/zsh: `activate`):

```bash
source venv/bin/activate.fish
python hash_auth/autenticacao_hash.py
```

Se o venv nao existir: `python3 -m venv venv && venv/bin/pip install pycryptodome`
(a partir da raiz do repositorio).

Para cada esquema a demo mostra o pacote gerado por A, a verificacao de B com o
pacote intacto (AUTENTICA) e com um byte alterado por um atacante (REJEITADA).

## Observacoes

- **(c)** e **(d)** sao as unicas que dao nao-repudio: so A tem `PRa`.
- **(e)** com SHA-256 e vulneravel a *length extension* quando o segredo vem
  antes da mensagem (`H(S ‖ M)`); a ordem `H(M ‖ S)` da figura evita esse
  ataque, mas a construcao recomendada na pratica e o HMAC.
- Em **(b)** o hash cifrado tem tamanho variavel (Base64 com IV), entao o pacote
  leva 2 bytes finais com esse tamanho para B conseguir separar `M`.
