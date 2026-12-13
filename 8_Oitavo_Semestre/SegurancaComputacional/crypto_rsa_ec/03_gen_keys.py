#!/usr/bin/env python3
"""Gera pares de chaves RSA e EC via código (biblioteca `cryptography`) e salva em PEM."""

from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa, ec

KEYS_DIR = Path(__file__).parent / "keys"
KEYS_DIR.mkdir(exist_ok=True)


def save_private(key, path: Path):
    path.write_bytes(
        key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )
    )


def save_public(key, path: Path):
    path.write_bytes(
        key.public_key().public_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PublicFormat.SubjectPublicKeyInfo,
        )
    )


def gen_rsa():
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    save_private(key, KEYS_DIR / "python_rsa_priv.pem")
    save_public(key, KEYS_DIR / "python_rsa_pub.pem")


def gen_ec():
    key = ec.generate_private_key(ec.SECP256R1())
    save_private(key, KEYS_DIR / "python_ec_priv.pem")
    save_public(key, KEYS_DIR / "python_ec_pub.pem")


if __name__ == "__main__":
    gen_rsa()
    gen_ec()
    print(f"Chaves geradas em: {KEYS_DIR}")
    for f in sorted(KEYS_DIR.glob("python_*")):
        print(" -", f.name)
