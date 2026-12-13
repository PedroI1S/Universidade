#Pedro Mariano dos Santos, RA:2562790
#
# Lado do DESTINATARIO: recebe o anexo do email gerado por emissor.py,
# decifra (se veio cifrado com AES) e verifica a assinatura DSA com a chave
# publica do emissor.
#
# Arquivo autocontido de proposito: e ele que vai para o colega, entao so
# depende do pycryptodome (pip install pycryptodome). A decifragem AES-GCM
# segue o mesmo formato de AES/cripto_AES.py:
#   Base64( [1 byte id do modo = 5 (GCM)] [nonce 16] [tag 16] [ciphertext] )
#
# Uso:
#   python verificador.py mensagem_assinada.json --chave-publica dsa_pub.pem
#   python verificador.py mensagem_assinada.json --chave-publica dsa_pub.pem --chave-aes chave_aes.txt
#   python verificador.py email.eml --chave-publica dsa_pub.pem   (email salvo inteiro)
# Codigo de saida: 0 = assinatura valida, 1 = invalida ou erro.

import argparse
import base64
import binascii
import json
import sys
from email import message_from_bytes, policy
from pathlib import Path

from Crypto.Cipher import AES
from Crypto.Hash import SHA256
from Crypto.PublicKey import DSA
from Crypto.Signature import DSS

FORMATO = "dsa-email-v1"
ID_MODO_GCM = 5
TAM_NONCE_GCM = 16
TAM_TAG_GCM = 16


class ErroVerificacao(Exception):
    pass


# ------------------------------------------------------------------ entrada

def ler_pacote(caminho: Path) -> dict:
    """Aceita o anexo .json direto ou o email inteiro salvo como .eml."""
    dados = caminho.read_bytes()
    if caminho.suffix.lower() == ".eml":
        email = message_from_bytes(dados, policy=policy.default)
        for anexo in email.iter_attachments():
            if (anexo.get_filename() or "").lower().endswith(".json"):
                dados = anexo.get_content()
                dados = dados.encode("utf-8") if isinstance(dados, str) else dados
                break
        else:
            raise ErroVerificacao("nenhum anexo .json encontrado no email")
    try:
        pacote = json.loads(dados)
    except ValueError as erro:
        raise ErroVerificacao("anexo nao e um JSON valido") from erro
    if not isinstance(pacote, dict) or pacote.get("formato") != FORMATO:
        raise ErroVerificacao(f"formato desconhecido (esperado '{FORMATO}')")
    return pacote


def _b64(texto: str, campo: str) -> bytes:
    try:
        return base64.b64decode(texto, validate=True)
    except (binascii.Error, TypeError) as erro:
        raise ErroVerificacao(f"campo '{campo}' nao esta em Base64 valido") from erro


# ------------------------------------------------------------------ AES

def _chave_aes(chave: str) -> bytes:
    # aceita a chave em texto ou o arquivo chave_aes.txt gerado pelo emissor
    if Path(chave).is_file():
        chave = Path(chave).read_text(encoding="ascii").strip()
    try:
        dados = base64.urlsafe_b64decode(chave + "=" * (-len(chave) % 4))
    except (binascii.Error, ValueError) as erro:
        raise ErroVerificacao("chave AES invalida (esperado Base64)") from erro
    if len(dados) not in (16, 32):
        raise ErroVerificacao("chave AES deve ter 128 ou 256 bits")
    return dados


def decifrar_aes_gcm(dados_b64: str, chave: str) -> bytes:
    bruto = _b64(dados_b64, "dados")
    if len(bruto) < 1 + TAM_NONCE_GCM + TAM_TAG_GCM or bruto[0] != ID_MODO_GCM:
        raise ErroVerificacao("criptograma AES truncado ou em modo diferente de GCM")
    nonce = bruto[1:1 + TAM_NONCE_GCM]
    tag = bruto[1 + TAM_NONCE_GCM:1 + TAM_NONCE_GCM + TAM_TAG_GCM]
    texto_cifrado = bruto[1 + TAM_NONCE_GCM + TAM_TAG_GCM:]
    cipher = AES.new(_chave_aes(chave), AES.MODE_GCM, nonce=nonce)
    try:
        return cipher.decrypt_and_verify(texto_cifrado, tag)
    except ValueError as erro:
        raise ErroVerificacao("falha ao decifrar: chave AES errada ou anexo adulterado") from erro


def abrir_pacote(pacote: dict, chave_aes: str = None) -> dict:
    """Devolve o conteudo em claro (nome_arquivo, mensagem_b64, assinatura_b64)."""
    if not pacote.get("cifrado"):
        return pacote
    if not chave_aes:
        raise ErroVerificacao("o anexo esta cifrado: informe --chave-aes")
    try:
        return json.loads(decifrar_aes_gcm(pacote.get("dados", ""), chave_aes))
    except ValueError as erro:
        raise ErroVerificacao("conteudo decifrado nao e um JSON valido") from erro


# ------------------------------------------------------------------ DSA

def carregar_chave_publica(caminho: Path) -> DSA.DsaKey:
    try:
        chave = DSA.import_key(caminho.read_bytes())
    except ValueError as erro:
        raise ErroVerificacao(f"{caminho} nao e uma chave DSA valida") from erro
    if chave.has_private():
        # funciona, mas indica que o emissor mandou a chave errada
        print("AVISO: o arquivo de chave contem a chave PRIVADA; so a publica e necessaria.")
        chave = chave.public_key()
    return chave


def impressao_digital(chave_publica: DSA.DsaKey) -> str:
    h = SHA256.new(chave_publica.export_key(format="DER")).hexdigest().upper()
    return ":".join(h[i:i + 4] for i in range(0, len(h), 4))


def assinatura_valida(mensagem: bytes, assinatura: bytes, chave_publica: DSA.DsaKey) -> bool:
    try:
        DSS.new(chave_publica, "fips-186-3", encoding="der").verify(SHA256.new(mensagem), assinatura)
        return True
    except ValueError:
        return False


# ------------------------------------------------------------------ main

def verificar(caminho: Path, chave_publica: Path, chave_aes: str = None,
              saida: Path = None) -> bool:
    pacote = ler_pacote(caminho)
    conteudo = abrir_pacote(pacote, chave_aes)
    mensagem = _b64(conteudo.get("mensagem_b64", ""), "mensagem_b64")
    assinatura = _b64(conteudo.get("assinatura_b64", ""), "assinatura_b64")
    pu = carregar_chave_publica(chave_publica)

    print(f"Anexo               : {caminho}")
    print(f"Cifrado             : {'sim (' + pacote.get('cifra', 'AES') + ') - decifrado' if pacote.get('cifrado') else 'nao'}")
    print(f"Algoritmo           : {conteudo.get('algoritmo', '?')}")
    print(f"Chave publica usada : {impressao_digital(pu)}")

    if not assinatura_valida(mensagem, assinatura, pu):
        print("\nASSINATURA INVALIDA: a mensagem foi alterada ou nao foi assinada por esta chave.")
        print("Arquivo NAO foi salvo.")
        return False

    # Path(...).name impede que um nome malicioso (ex.: ../../x) escape da pasta
    nome = Path(conteudo.get("nome_arquivo") or "mensagem.bin").name or "mensagem.bin"
    destino = (saida or caminho.parent) / f"verificado_{nome}"
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(mensagem)

    print("\nASSINATURA VALIDA: a mensagem veio do dono da chave e nao foi alterada.")
    print(f"Arquivo recuperado  : {destino} ({len(mensagem)} bytes)")
    try:
        texto = mensagem.decode("utf-8")
        if all(c.isprintable() or c.isspace() for c in texto[:500]):
            print("Conteudo:\n" + texto[:500] + ("..." if len(texto) > 500 else ""))
    except UnicodeDecodeError:
        pass
    return True


def main() -> None:
    parser = argparse.ArgumentParser(description="Decifra (se preciso) e verifica assinatura DSA.")
    parser.add_argument("anexo", nargs="?", help="mensagem_assinada.json ou o email salvo (.eml)")
    parser.add_argument("--chave-publica", "-p", help="PEM com a chave publica DSA do emissor")
    parser.add_argument("--chave-aes", "-k", help="chave AES (Base64) ou arquivo chave_aes.txt, se o anexo veio cifrado")
    parser.add_argument("--saida", "-o", help="pasta onde salvar o arquivo verificado")
    args = parser.parse_args()

    anexo = args.anexo or input("Anexo recebido (.json ou .eml): ").strip()
    chave_publica = args.chave_publica or input("Chave publica do emissor (.pem): ").strip()
    try:
        pacote_cifrado = ler_pacote(Path(anexo)).get("cifrado")
        chave_aes = args.chave_aes or (input("Anexo cifrado. Chave AES: ").strip() if pacote_cifrado else None)
        ok = verificar(Path(anexo), Path(chave_publica), chave_aes, Path(args.saida) if args.saida else None)
    except (OSError, ErroVerificacao) as erro:
        print(f"Erro: {erro}")
        ok = False
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
