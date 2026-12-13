#Pedro Mariano dos Santos, RA:2562790
#
# Demo didatica dos modos de operacao do AES implementados em cripto_AES.py.
# Cifra a mesma mensagem de exemplo em cada modo e mostra, em hexadecimal,
# como o criptograma fica montado: [id do modo][IV/nonce][tag GCM][ciphertext].

import base64

from Crypto.Cipher import AES

from cripto_AES import (
    _MODOS,
    _MODOS_POR_ID,
    TAMANHO_TAG_GCM,
    criptografar_bytes,
    descriptografar_bytes,
    gerar_chave,
)

# Os dois primeiros blocos de 16 bytes sao identicos de proposito: no modo
# ECB isso gera dois blocos de ciphertext identicos, evidenciando o
# vazamento de padroes que os outros modos nao tem.
_BLOCO_REPETIDO = b"Ataque ao amanhe"  # exatamente 16 bytes
MENSAGEM_EXEMPLO = _BLOCO_REPETIDO * 2 + b"Fim da mensagem de exemplo."


def _quebrar_criptograma(criptograma_b64: bytes):
    bruto = base64.b64decode(criptograma_b64)
    modo_id = bruto[0]
    modo, _constante, tam_iv, _usa_padding, usa_tag = _MODOS_POR_ID[modo_id]
    tam_tag = TAMANHO_TAG_GCM if usa_tag else 0
    resto = bruto[1:]
    iv_ou_nonce = resto[:tam_iv]
    tag = resto[tam_iv:tam_iv + tam_tag]
    texto_cifrado = resto[tam_iv + tam_tag:]
    return modo, iv_ou_nonce, tag, texto_cifrado


def demonstrar_modo(modo: str, bits: int = 256) -> None:
    chave = gerar_chave(bits)
    print(f"\n--- Modo {modo} (chave de {bits} bits) ---")
    print(f"Texto claro : {MENSAGEM_EXEMPLO}")
    print(f"Chave (b64) : {chave}")

    criptograma = criptografar_bytes(MENSAGEM_EXEMPLO, chave, modo)
    _, iv_ou_nonce, tag, texto_cifrado = _quebrar_criptograma(criptograma)

    print(f"IV/nonce    : {iv_ou_nonce.hex() or '(nao usa)'}")
    print(f"Tag (GCM)   : {tag.hex() or '(nao usa)'}")
    print(f"Ciphertext  : {texto_cifrado.hex()}")

    if modo == "ECB":
        blocos = [texto_cifrado[i:i + AES.block_size] for i in range(0, len(texto_cifrado), AES.block_size)]
        repetidos = len(blocos) != len(set(blocos))
        print(f"Blocos de 16 bytes iguais entre si? {'SIM (vaza padrao!)' if repetidos else 'nao neste exemplo'}")

    decifrado = descriptografar_bytes(criptograma, chave)
    print(f"Decifrado   : {decifrado}")
    print(f"Confere?    : {'OK' if decifrado == MENSAGEM_EXEMPLO else 'FALHOU'}")


def demonstrar_todos(bits: int = 256) -> None:
    for modo in _MODOS:
        demonstrar_modo(modo, bits)


def _ler_bits() -> int:
    escolha = input("Tamanho da chave (128/256) [256]: ").strip() or "256"
    if escolha not in ("128", "256"):
        raise ValueError("Tamanho invalido: escolha 128 ou 256.")
    return int(escolha)


def main() -> None:
    modos = list(_MODOS)
    while True:
        print("\n=== Demo dos modos de operacao do AES ===")
        for i, modo in enumerate(modos, start=1):
            print(f"{i} - {modo}")
        print(f"{len(modos) + 1} - Rodar todos os modos")
        print("0 - Sair")
        escolha = input("Escolha uma opcao: ").strip()
        try:
            if escolha == "0":
                print("Programa encerrado.")
                break
            elif escolha == str(len(modos) + 1):
                demonstrar_todos(_ler_bits())
            elif escolha.isdigit() and 1 <= int(escolha) <= len(modos):
                demonstrar_modo(modos[int(escolha) - 1], _ler_bits())
            else:
                print("Opcao invalida.")
        except ValueError as erro:
            print(f"Erro: {erro}")


if __name__ == "__main__":
    main()
