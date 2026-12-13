#Pedro Mariano dos Santos, RA:2562790
#
# Continuacao da atividade de DES: mesma ideia de esteganografia em PDF,
# agora com AES (128/256 bits) e todos os modos de operacao pedidos.
#
# Formato do criptograma (antes do Base64):
#   [1 byte: id do modo] [IV/nonce, se o modo usar] [tag, so no GCM] [ciphertext]
# O id do modo vai junto para que descriptografar_bytes() nao precise que o
# usuario informe de novo qual modo foi usado - so a chave.

import base64
import secrets
from pathlib import Path
from typing import Union

from Crypto.Cipher import AES
from Crypto.Util.Padding import pad, unpad


MARCADOR_INICIO_PDF = b"\n%AES-HIDDEN-BEGIN\n"
MARCADOR_FIM_PDF = b"\n%AES-HIDDEN-END\n"

TAMANHOS_CHAVE_BITS = (128, 256)

# id do modo -> (constante PyCryptodome, tamanho do IV/nonce em bytes, usa padding, usa tag)
_MODOS = {
    "ECB": (0, AES.MODE_ECB, 0, True, False),
    "CBC": (1, AES.MODE_CBC, AES.block_size, True, False),
    "CFB": (2, AES.MODE_CFB, AES.block_size, False, False),
    "OFB": (3, AES.MODE_OFB, AES.block_size, False, False),
    "CTR": (4, AES.MODE_CTR, 8, False, False),   # nonce de 8 bytes + contador de 8 bytes
    "GCM": (5, AES.MODE_GCM, 16, False, True),
}
_MODOS_POR_ID = {info[0]: (nome, *info[1:]) for nome, info in _MODOS.items()}
TAMANHO_TAG_GCM = 16


def gerar_chave(bits: int = 256) -> str:
    if bits not in TAMANHOS_CHAVE_BITS:
        raise ValueError(f"Tamanho de chave invalido: use {TAMANHOS_CHAVE_BITS} bits.")
    return base64.urlsafe_b64encode(secrets.token_bytes(bits // 8)).decode("ascii").rstrip("=")


def _chave_bytes(chave: str) -> bytes:
    try:
        dados = base64.urlsafe_b64decode(chave + "=" * (-len(chave) % 4))
    except Exception as erro:
        raise ValueError("Chave invalida: use uma chave Base64.") from erro
    if len(dados) * 8 not in TAMANHOS_CHAVE_BITS:
        raise ValueError(f"A chave AES deve ter {TAMANHOS_CHAVE_BITS} bits (16 ou 32 bytes).")
    return dados


def criptografar_bytes(dados: bytes, chave: str, modo: str) -> bytes:
    modo = modo.upper()
    if modo not in _MODOS:
        raise ValueError(f"Modo invalido: escolha entre {tuple(_MODOS)}.")
    modo_id, constante, tam_iv, usa_padding, usa_tag = _MODOS[modo]
    chave_bytes = _chave_bytes(chave)

    if constante == AES.MODE_ECB:
        cipher = AES.new(chave_bytes, constante)
        iv_ou_nonce = b""
    else:
        # nonce/IV pseudoaleatorio gerado a cada chamada (nunca reaproveitado)
        cipher = AES.new(chave_bytes, constante)
        iv_ou_nonce = cipher.iv if hasattr(cipher, "iv") else cipher.nonce

    if usa_tag:
        texto_cifrado, tag = cipher.encrypt_and_digest(dados)
    else:
        texto_cifrado = cipher.encrypt(pad(dados, AES.block_size) if usa_padding else dados)
        tag = b""

    cabecalho = bytes([modo_id]) + iv_ou_nonce + tag
    return base64.b64encode(cabecalho + texto_cifrado)


def descriptografar_bytes(dados: bytes, chave: str) -> bytes:
    try:
        bruto = base64.b64decode(b"".join(dados.split()), validate=True)
    except Exception as erro:
        raise ValueError("Entrada criptografada nao esta em Base64 valido.") from erro
    if not bruto:
        raise ValueError("Criptograma vazio.")

    modo_id = bruto[0]
    if modo_id not in _MODOS_POR_ID:
        raise ValueError("Identificador de modo desconhecido no criptograma.")
    modo, constante, tam_iv, usa_padding, usa_tag = _MODOS_POR_ID[modo_id]
    tam_tag = TAMANHO_TAG_GCM if usa_tag else 0

    resto = bruto[1:]
    if len(resto) < tam_iv + tam_tag:
        raise ValueError("Criptograma truncado ou corrompido.")
    iv_ou_nonce = resto[:tam_iv]
    tag = resto[tam_iv:tam_iv + tam_tag]
    texto_cifrado = resto[tam_iv + tam_tag:]

    chave_bytes = _chave_bytes(chave)
    if constante == AES.MODE_ECB:
        cipher = AES.new(chave_bytes, constante)
    elif modo == "CTR":
        cipher = AES.new(chave_bytes, constante, nonce=iv_ou_nonce)
    elif modo == "GCM":
        cipher = AES.new(chave_bytes, constante, nonce=iv_ou_nonce)
    else:
        cipher = AES.new(chave_bytes, constante, iv=iv_ou_nonce)

    try:
        if usa_tag:
            return cipher.decrypt_and_verify(texto_cifrado, tag)
        saida = cipher.decrypt(texto_cifrado)
        return unpad(saida, AES.block_size) if usa_padding else saida
    except ValueError as erro:
        raise ValueError("Falha ao descriptografar: chave incorreta ou dados corrompidos.") from erro


def ocultar_em_pdf(
    pdf_capa: Union[str, Path],
    mensagem: bytes,
    saida: Union[str, Path],
    chave: str,
    modo: str,
) -> None:
    capa = Path(pdf_capa).read_bytes()
    cifrado = criptografar_bytes(mensagem, chave, modo)
    Path(saida).write_bytes(capa + MARCADOR_INICIO_PDF + cifrado + MARCADOR_FIM_PDF)


def extrair_de_pdf(pdf: Union[str, Path], chave: str) -> bytes:
    dados = Path(pdf).read_bytes()
    inicio = dados.rfind(MARCADOR_INICIO_PDF)
    fim = dados.find(MARCADOR_FIM_PDF, inicio + len(MARCADOR_INICIO_PDF))
    if inicio < 0 or fim < 0:
        raise ValueError("Este PDF nao possui uma mensagem AES escondida.")
    cifrado = dados[inicio + len(MARCADOR_INICIO_PDF):fim]
    return descriptografar_bytes(cifrado, chave)


def processar_txt(
    entrada: Union[str, Path],
    saida: Union[str, Path],
    chave: str,
    descriptografar: bool = False,
    modo: str = "CBC",
) -> None:
    dados = Path(entrada).read_bytes()
    resultado = (
        descriptografar_bytes(dados, chave)
        if descriptografar
        else criptografar_bytes(dados, chave, modo)
    )
    Path(saida).write_bytes(resultado)


def _ler_chave() -> str:
    chave = input("Digite a chave AES: ").strip()
    if not chave:
        raise ValueError("A chave nao pode ficar vazia.")
    return chave


def _ler_tamanho_chave() -> int:
    escolha = input("Tamanho da chave (128/256) [256]: ").strip() or "256"
    if escolha not in ("128", "256"):
        raise ValueError("Tamanho invalido: escolha 128 ou 256.")
    return int(escolha)


def _ler_modo() -> str:
    opcoes = list(_MODOS)
    print("Modos disponiveis: " + ", ".join(opcoes))
    modo = (input("Escolha o modo [CBC]: ").strip() or "CBC").upper()
    if modo not in _MODOS:
        raise ValueError(f"Modo invalido: escolha entre {opcoes}.")
    return modo


def _caminho_saida(caminho: Union[str, Path], prefixo: str) -> Path:
    entrada = Path(caminho)
    return entrada.with_name(f"{prefixo}_{entrada.stem}{entrada.suffix}")


def main() -> None:
    while True:
        print("\n=== AES (128/256) com modos ECB/CBC/CFB/OFB/CTR/GCM ===")
        print("1 - Criptografar arquivo TXT")
        print("2 - Descriptografar arquivo TXT")
        print("3 - Esconder mensagem em PDF")
        print("4 - Extrair mensagem escondida do PDF")
        print("0 - Sair")
        escolha = input("Escolha uma opcao: ").strip()
        try:
            if escolha == "1":
                entrada = input("Arquivo TXT de entrada: ").strip()
                saida = _caminho_saida(entrada, "crypto")
                bits = _ler_tamanho_chave()
                modo = _ler_modo()
                chave = gerar_chave(bits)
                processar_txt(entrada, saida, chave, modo=modo)
                print(f"\nChave gerada ({bits} bits): {chave}\nModo: {modo}\nArquivo criado: {saida}")
            elif escolha == "2":
                entrada = input("Arquivo TXT criptografado: ").strip()
                saida = _caminho_saida(entrada, "saida")
                processar_txt(entrada, saida, _ler_chave(), descriptografar=True)
                print(f"\nArquivo criado: {saida}")
            elif escolha == "3":
                mensagem = input("Arquivo TXT com a mensagem: ").strip()
                capa = input("PDF que sera usado como capa: ").strip()
                saida = _caminho_saida(capa, "crypto")
                bits = _ler_tamanho_chave()
                modo = _ler_modo()
                chave = gerar_chave(bits)
                ocultar_em_pdf(capa, Path(mensagem).read_bytes(), saida, chave, modo)
                print(f"\nChave gerada ({bits} bits): {chave}\nModo: {modo}\nArquivo criado: {saida}")
            elif escolha == "4":
                pdf = input("PDF com mensagem escondida: ").strip()
                saida = _caminho_saida(pdf, "saida").with_suffix(".txt")
                Path(saida).write_bytes(extrair_de_pdf(pdf, _ler_chave()))
                print(f"\nArquivo criado: {saida}")
            elif escolha == "0":
                print("Programa encerrado.")
                break
            else:
                print("Opcao invalida.")
        except (OSError, ValueError) as erro:
            print(f"Erro: {erro}")


if __name__ == "__main__":
    main()
