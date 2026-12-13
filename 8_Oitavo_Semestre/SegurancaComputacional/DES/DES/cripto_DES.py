#Pedro Mariano dos Santos, RA:2562790
#Fui o primeiro a apresentar em aula
#
# Mesnsagem escondida no PDF
# Chave gerada automaticamente (para facilitar)
# Mostrada quando eh gerado o arquivo criptografado

import base64
import secrets
from pathlib import Path
from typing import Union

from Crypto.Cipher import DES
from Crypto.Util.Padding import pad, unpad


MARCADOR_INICIO_PDF = b"\n%DES-HIDDEN-BEGIN\n"
MARCADOR_FIM_PDF = b"\n%DES-HIDDEN-END\n"


def gerar_chave() -> str:
    return base64.urlsafe_b64encode(secrets.token_bytes(8)).decode("ascii").rstrip("=")


def _chave_bytes(chave: str) -> bytes:
    try:
        dados = base64.urlsafe_b64decode(chave + "=" * (-len(chave) % 4))
    except Exception as erro:
        raise ValueError("Chave invalida: use uma chave Base64.") from erro
    if len(dados) != 8:
        raise ValueError("A chave DES deve representar exatamente 8 bytes.")
    return dados


def criptografar_bytes(data: bytes, chave: str) -> bytes:
    cipher = DES.new(_chave_bytes(chave), DES.MODE_ECB)
    return base64.b64encode(cipher.encrypt(pad(data, DES.block_size)))


def descriptografar_bytes(data: bytes, chave: str) -> bytes:
    try:
        cifrado = base64.b64decode(b"".join(data.split()), validate=True)
    except Exception as erro:
        raise ValueError("Entrada criptografada nao esta em Base64 valido.") from erro
    cipher = DES.new(_chave_bytes(chave), DES.MODE_ECB)
    try:
        return unpad(cipher.decrypt(cifrado), DES.block_size)
    except ValueError as erro:
        raise ValueError("Padding DES invalido ou chave incorreta.") from erro


def ocultar_em_pdf(
    pdf_capa: Union[str, Path],
    mensagem: bytes,
    saida: Union[str, Path],
    chave: str,
) -> None:
    capa = Path(pdf_capa).read_bytes()
    cifrado = criptografar_bytes(mensagem, chave)
    Path(saida).write_bytes(capa + MARCADOR_INICIO_PDF + cifrado + MARCADOR_FIM_PDF)


def extrair_de_pdf(pdf: Union[str, Path], chave: str) -> bytes:
    dados = Path(pdf).read_bytes()
    inicio = dados.rfind(MARCADOR_INICIO_PDF)
    fim = dados.find(MARCADOR_FIM_PDF, inicio + len(MARCADOR_INICIO_PDF))
    if inicio < 0 or fim < 0:
        raise ValueError("Este PDF nao possui uma mensagem DES escondida.")
    cifrado = dados[inicio + len(MARCADOR_INICIO_PDF):fim]
    return descriptografar_bytes(cifrado, chave)


def processar_txt(
    entrada: Union[str, Path],
    saida: Union[str, Path],
    chave: str,
    descriptografar: bool = False,
) -> None:
    dados = Path(entrada).read_bytes()
    resultado = (
        descriptografar_bytes(dados, chave)
        if descriptografar
        else criptografar_bytes(dados, chave)
    )
    Path(saida).write_bytes(resultado)


def _ler_chave() -> str:
    chave = input("Digite a chave DES: ").strip()
    if not chave:
        raise ValueError("A chave nao pode ficar vazia.")
    return chave


def _caminho_saida(caminho: Union[str, Path], prefixo: str) -> Path:
    entrada = Path(caminho)
    return entrada.with_name(f"{prefixo}_{entrada.stem}{entrada.suffix}")


def main() -> None:
    while True:
        print("\n=== DES e esteganografia em PDF ===")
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
                chave = gerar_chave()
                processar_txt(entrada, saida, chave)
                print(f"\nChave gerada: {chave}\nArquivo criado: {saida}")
            elif escolha == "2":
                entrada = input("Arquivo TXT criptografado: ").strip()
                saida = _caminho_saida(entrada, "saida")
                processar_txt(entrada, saida, _ler_chave(), descriptografar=True)
                print(f"\nArquivo criado: {saida}")
            elif escolha == "3":
                mensagem = input("Arquivo TXT com a mensagem: ").strip()
                capa = input("PDF que sera usado como capa: ").strip()
                saida = _caminho_saida(capa, "crypto")
                chave = gerar_chave()
                ocultar_em_pdf(capa, Path(mensagem).read_bytes(), saida, chave)
                print(f"\nChave gerada: {chave}\nArquivo criado: {saida}")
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
