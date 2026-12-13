#!/usr/bin/env python3
"""Carrega um par de chaves RSA (PEM) e cifra/decifra uma mensagem curta com RSA-OAEP.

RSA suporta criptografia assimétrica diretamente, por isso a mensagem é cifrada
com a chave pública e decifrada com a chave privada correspondente.
"""

from pathlib import Path

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding

KEYS_DIR = Path(__file__).parent / "keys"
PRIV_PATH = KEYS_DIR / "python_rsa_priv.pem"
PUB_PATH = KEYS_DIR / "python_rsa_pub.pem"

OAEP_PADDING = padding.OAEP(
    mgf=padding.MGF1(algorithm=hashes.SHA256()),
    algorithm=hashes.SHA256(),
    label=None,
)


def load_private_key(path: Path):
    return serialization.load_pem_private_key(path.read_bytes(), password=None)


def load_public_key(path: Path):
    return serialization.load_pem_public_key(path.read_bytes())


def encrypt(public_key, message: bytes) -> bytes:
    return public_key.encrypt(message, OAEP_PADDING)


def decrypt(private_key, ciphertext: bytes) -> bytes:
    return private_key.decrypt(ciphertext, OAEP_PADDING)


if __name__ == "__main__":
    private_key = load_private_key(PRIV_PATH)
    public_key = load_public_key(PUB_PATH)

    mensagem = b"Mensagem secreta RSA"
    print("Mensagem original :", mensagem.decode())

    ciphertext = encrypt(public_key, mensagem)
    print("Cifrado (hex)     :", ciphertext.hex())

    plaintext = decrypt(private_key, ciphertext)
    print("Decifrado         :", plaintext.decode())

    assert plaintext == mensagem
    print("OK: mensagem decifrada confere com a original.")
