#!/usr/bin/env python3
"""Carrega um par de chaves EC (PEM) e cifra/decifra uma mensagem curta.

Chaves EC (ECDSA/ECDH) NAO fazem criptografia assimetrica direta como o RSA.
O esquema padrao (ECIES) e:
  1. Gerar um par de chaves efemero do lado de quem cifra.
  2. Fazer ECDH entre a chave privada efemera e a chave publica estatica do
     destinatario -> segredo compartilhado.
  3. Derivar uma chave simetrica do segredo com HKDF.
  4. Cifrar a mensagem com AES-256-GCM usando essa chave.
Para decifrar, o destinatario faz ECDH entre sua chave privada estatica e a
chave publica efemera recebida, chegando ao mesmo segredo/chave simetrica.
"""

from pathlib import Path

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.hkdf import HKDF
import os

KEYS_DIR = Path(__file__).parent / "keys"
PRIV_PATH = KEYS_DIR / "python_ec_priv.pem"  # par estatico do destinatario
PUB_PATH = KEYS_DIR / "python_ec_pub.pem"


def load_private_key(path: Path):
    return serialization.load_pem_private_key(path.read_bytes(), password=None)


def load_public_key(path: Path):
    return serialization.load_pem_public_key(path.read_bytes())


def derive_key(shared_secret: bytes) -> bytes:
    return HKDF(
        algorithm=hashes.SHA256(),
        length=32,
        salt=None,
        info=b"ec-encrypt-decrypt-demo",
    ).derive(shared_secret)


def encrypt(recipient_public_key, message: bytes):
    ephemeral_key = ec.generate_private_key(recipient_public_key.curve)
    shared_secret = ephemeral_key.exchange(ec.ECDH(), recipient_public_key)
    symmetric_key = derive_key(shared_secret)

    nonce = os.urandom(12)
    ciphertext = AESGCM(symmetric_key).encrypt(nonce, message, None)

    ephemeral_public_bytes = ephemeral_key.public_key().public_bytes(
        encoding=serialization.Encoding.X962,
        format=serialization.PublicFormat.UncompressedPoint,
    )
    return ephemeral_public_bytes, nonce, ciphertext


def decrypt(recipient_private_key, ephemeral_public_bytes: bytes, nonce: bytes, ciphertext: bytes) -> bytes:
    ephemeral_public_key = ec.EllipticCurvePublicKey.from_encoded_point(
        recipient_private_key.curve, ephemeral_public_bytes
    )
    shared_secret = recipient_private_key.exchange(ec.ECDH(), ephemeral_public_key)
    symmetric_key = derive_key(shared_secret)
    return AESGCM(symmetric_key).decrypt(nonce, ciphertext, None)


if __name__ == "__main__":
    recipient_private_key = load_private_key(PRIV_PATH)
    recipient_public_key = load_public_key(PUB_PATH)

    mensagem = b"Mensagem secreta EC"
    print("Mensagem original :", mensagem.decode())

    ephemeral_public_bytes, nonce, ciphertext = encrypt(recipient_public_key, mensagem)
    print("Cifrado (hex)     :", ciphertext.hex())

    plaintext = decrypt(recipient_private_key, ephemeral_public_bytes, nonce, ciphertext)
    print("Decifrado         :", plaintext.decode())

    assert plaintext == mensagem
    print("OK: mensagem decifrada confere com a original.")
