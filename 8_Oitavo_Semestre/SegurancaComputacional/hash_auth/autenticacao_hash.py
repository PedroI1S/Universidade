#Pedro Mariano dos Santos, RA:2562790
#
# Autenticacao de mensagens com funcao hash - os seis esquemas (a)-(f) da
# figura MessageAuth (Stallings). Reaproveita:
#   - AES/cripto_AES.py           -> E(K, .) / D(K, .) (AES-256-CBC)
#   - crypto_rsa_ec/keys/*.pem    -> par RSA 2048 da atividade anterior (PRa/PUa)
#
# Notacao usada nos nomes das funcoes:
#   M = mensagem, H = SHA-256, || = concatenacao, K = chave simetrica AES,
#   PRa/PUa = chave privada/publica RSA de A, S = segredo compartilhado.
#
# Cada esquema tem um par origem_X() (lado A, monta o pacote) e destino_X()
# (lado B, recebe o pacote, recalcula e compara). destino_X() devolve M se a
# mensagem for autentica e levanta FalhaAutenticacao caso contrario.

import base64
import hmac
import secrets
import sys
from pathlib import Path

from Crypto.Hash import SHA256
from Crypto.PublicKey import RSA
from Crypto.Signature import pkcs1_15

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "AES"))
from cripto_AES import criptografar_bytes, descriptografar_bytes, gerar_chave  # noqa: E402

# CBC de proposito: GCM ja autenticaria sozinho e mascararia o papel do hash.
MODO_AES = "CBC"
TAM_HASH = SHA256.digest_size  # 32 bytes

DIR_CHAVES_RSA = RAIZ / "crypto_rsa_ec" / "keys"
DIR_CHAVES_LOCAL = Path(__file__).resolve().parent / "keys"

# DigestInfo DER do SHA-256, usado no preenchimento PKCS#1 v1.5 (RFC 8017, 9.2)
PREFIXO_DIGESTINFO_SHA256 = bytes.fromhex("3031300d060960864801650304020105000420")


class FalhaAutenticacao(Exception):
    pass


# ---------------------------------------------------------------- primitivas

def H(dados: bytes) -> bytes:
    return SHA256.new(dados).digest()


def E_sim(K: str, dados: bytes) -> bytes:
    return criptografar_bytes(dados, K, MODO_AES)


def D_sim(K: str, dados: bytes) -> bytes:
    try:
        return descriptografar_bytes(dados, K)
    except ValueError as erro:
        # padding invalido apos adulteracao tambem conta como falha de autenticacao
        raise FalhaAutenticacao(f"falha ao decifrar com K ({erro})") from erro


def E_priv(PRa: RSA.RsaKey, h: bytes) -> bytes:
    """E(PRa, h): RSA com a chave privada sobre o hash ja calculado (PKCS#1 v1.5)."""
    return pkcs1_15.new(PRa).sign(_HashPronto(h))


def D_pub(PUa: RSA.RsaKey, assinatura: bytes) -> bytes:
    """D(PUa, s): RSA com a chave publica; devolve o hash que A cifrou.

    O desempacotamento e estrito (formato exato 00 01 FF..FF 00 DigestInfo h)
    para nao abrir espaco para falsificacoes do tipo Bleichenbacher'06.
    """
    k = PUa.size_in_bytes()
    if len(assinatura) != k:
        raise FalhaAutenticacao("assinatura com tamanho invalido")
    em = pow(int.from_bytes(assinatura, "big"), PUa.e, PUa.n).to_bytes(k, "big")
    t_len = len(PREFIXO_DIGESTINFO_SHA256) + TAM_HASH
    esperado_inicio = b"\x00\x01" + b"\xff" * (k - t_len - 3) + b"\x00" + PREFIXO_DIGESTINFO_SHA256
    if not hmac.compare_digest(em[:-TAM_HASH], esperado_inicio):
        raise FalhaAutenticacao("assinatura RSA com formato invalido")
    return em[-TAM_HASH:]


class _HashPronto:
    """Adaptador para o pkcs1_15 assinar um digest ja calculado (o passo H da figura)."""

    oid = SHA256.new().oid
    digest_size = TAM_HASH

    def __init__(self, digest: bytes):
        self._digest = digest

    def digest(self) -> bytes:
        return self._digest


def _concat(M: bytes, sufixo: bytes) -> bytes:
    return M + sufixo


def _separar(pacote: bytes, tam_sufixo: int):
    if len(pacote) < tam_sufixo:
        raise FalhaAutenticacao("pacote truncado")
    return pacote[:-tam_sufixo], pacote[-tam_sufixo:]


def _comparar(recebido: bytes, calculado: bytes) -> None:
    if not hmac.compare_digest(recebido, calculado):
        raise FalhaAutenticacao("hash recebido nao confere com o hash calculado")


# ------------------------------------------------------------- chaves / S

def carregar_par_rsa():
    """Reaproveita o par RSA gerado em crypto_rsa_ec; se nao existir, gera um local."""
    for pasta in (DIR_CHAVES_RSA, DIR_CHAVES_LOCAL):
        priv, pub = pasta / "python_rsa_priv.pem", pasta / "python_rsa_pub.pem"
        if priv.exists() and pub.exists():
            return RSA.import_key(priv.read_bytes()), RSA.import_key(pub.read_bytes())
    DIR_CHAVES_LOCAL.mkdir(exist_ok=True)
    chave = RSA.generate(2048)
    (DIR_CHAVES_LOCAL / "python_rsa_priv.pem").write_bytes(chave.export_key(pkcs=8))
    (DIR_CHAVES_LOCAL / "python_rsa_pub.pem").write_bytes(chave.public_key().export_key())
    return chave, chave.public_key()


def gerar_segredo(tam: int = 32) -> bytes:
    return secrets.token_bytes(tam)


# ------------------------------------------------------------------ (a)
# A -> B: E(K, [M || H(M)])     confidencialidade + autenticacao (K compartilhada)

def origem_a(M: bytes, K: str) -> bytes:
    return E_sim(K, _concat(M, H(M)))


def destino_a(pacote: bytes, K: str) -> bytes:
    M, h = _separar(D_sim(K, pacote), TAM_HASH)
    _comparar(h, H(M))
    return M


# ------------------------------------------------------------------ (b)
# A -> B: M || E(K, H(M))       so autenticacao; apenas o hash e cifrado

def origem_b(M: bytes, K: str) -> bytes:
    h_cifrado = E_sim(K, H(M))
    # E_sim devolve Base64 de tamanho variavel conforme o modo; guardamos o
    # tamanho em 2 bytes para B conseguir separar M do hash cifrado.
    return _concat(M, h_cifrado + len(h_cifrado).to_bytes(2, "big"))


def destino_b(pacote: bytes, K: str) -> bytes:
    resto, tam = _separar(pacote, 2)
    M, h_cifrado = _separar(resto, int.from_bytes(tam, "big"))
    _comparar(D_sim(K, h_cifrado), H(M))
    return M


# ------------------------------------------------------------------ (c)
# A -> B: M || E(PRa, H(M))     assinatura digital; autenticacao sem segredo compartilhado

def origem_c(M: bytes, PRa: RSA.RsaKey) -> bytes:
    return _concat(M, E_priv(PRa, H(M)))


def destino_c(pacote: bytes, PUa: RSA.RsaKey) -> bytes:
    M, assinatura = _separar(pacote, PUa.size_in_bytes())
    _comparar(D_pub(PUa, assinatura), H(M))
    return M


# ------------------------------------------------------------------ (d)
# A -> B: E(K, [M || E(PRa, H(M))])   assinatura digital + confidencialidade

def origem_d(M: bytes, K: str, PRa: RSA.RsaKey) -> bytes:
    return E_sim(K, _concat(M, E_priv(PRa, H(M))))


def destino_d(pacote: bytes, K: str, PUa: RSA.RsaKey) -> bytes:
    M, assinatura = _separar(D_sim(K, pacote), PUa.size_in_bytes())
    _comparar(D_pub(PUa, assinatura), H(M))
    return M


# ------------------------------------------------------------------ (e)
# A -> B: M || H(M || S)        autenticacao sem cifrar nada; S nunca trafega

def origem_e(M: bytes, S: bytes) -> bytes:
    return _concat(M, H(_concat(M, S)))


def destino_e(pacote: bytes, S: bytes) -> bytes:
    M, h = _separar(pacote, TAM_HASH)
    _comparar(h, H(_concat(M, S)))
    return M


# ------------------------------------------------------------------ (f)
# A -> B: E(K, [M || H(M || S)])     (e) + confidencialidade

def origem_f(M: bytes, K: str, S: bytes) -> bytes:
    return E_sim(K, origem_e(M, S))


def destino_f(pacote: bytes, K: str, S: bytes) -> bytes:
    return destino_e(D_sim(K, pacote), S)


# ------------------------------------------------------------------ demo

def _adulterar(pacote: bytes, cifrado: bool) -> bytes:
    """Simula um atacante no canal alterando um byte do pacote."""
    if cifrado:
        bruto = bytearray(base64.b64decode(pacote))
        bruto[len(bruto) // 2] ^= 0x01  # meio do ciphertext (depois de modo+IV)
        return base64.b64encode(bytes(bruto))
    bruto = bytearray(pacote)
    bruto[0] ^= 0x01  # troca o primeiro caractere de M
    return bytes(bruto)


def _mostrar(pacote: bytes) -> str:
    try:
        texto = pacote.decode("ascii")
        if texto.isprintable():
            return texto if len(texto) <= 90 else texto[:87] + "..."
    except UnicodeDecodeError:
        pass
    hexa = pacote.hex()
    return hexa if len(hexa) <= 90 else hexa[:87] + "..."


def main() -> None:
    M = (" ".join(sys.argv[1:]) or "Transferir R$ 100,00 para a conta 1234").encode()
    K = gerar_chave(256)
    S = gerar_segredo()
    PRa, PUa = carregar_par_rsa()

    print("=== Autenticacao de mensagens com hash (esquemas a-f) ===")
    print(f"M   = {M.decode()}")
    print(f"K   = {K}  (AES-256-{MODO_AES}, compartilhada por A e B)")
    print(f"S   = {S.hex()}  (segredo compartilhado, nao trafega)")
    print(f"PRa/PUa = RSA {PUa.size_in_bits()} bits\n")

    esquemas = [
        ("a", "E(K, [M || H(M)])", True, lambda: origem_a(M, K), lambda p: destino_a(p, K)),
        ("b", "M || E(K, H(M))", False, lambda: origem_b(M, K), lambda p: destino_b(p, K)),
        ("c", "M || E(PRa, H(M))", False, lambda: origem_c(M, PRa), lambda p: destino_c(p, PUa)),
        ("d", "E(K, [M || E(PRa, H(M))])", True, lambda: origem_d(M, K, PRa), lambda p: destino_d(p, K, PUa)),
        ("e", "M || H(M || S)", False, lambda: origem_e(M, S), lambda p: destino_e(p, S)),
        ("f", "E(K, [M || H(M || S)])", True, lambda: origem_f(M, K, S), lambda p: destino_f(p, K, S)),
    ]

    todos_ok = True
    for letra, formula, cifrado, origem, destino in esquemas:
        print(f"({letra}) {formula}")
        pacote = origem()
        print(f"    pacote ({len(pacote)} bytes): {_mostrar(pacote)}")

        try:
            recebida = destino(pacote)
            ok = recebida == M
            print(f"    B, pacote intacto   : AUTENTICA -> {recebida.decode()}")
        except FalhaAutenticacao as erro:
            ok = False
            print(f"    B, pacote intacto   : REJEITADA ({erro})  <- inesperado")

        try:
            destino(_adulterar(pacote, cifrado))
            ok = False
            print("    B, pacote adulterado: ACEITA  <- inesperado")
        except FalhaAutenticacao as erro:
            print(f"    B, pacote adulterado: REJEITADA ({erro})")

        todos_ok &= ok
        print()

    print("Resultado:", "todos os esquemas se comportaram como esperado." if todos_ok else "FALHA em algum esquema.")
    sys.exit(0 if todos_ok else 1)


if __name__ == "__main__":
    main()
