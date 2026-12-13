# Algoritmo didático baseado em oito matrizes.
# A chave de 16 letras é dividida em oito pares; cada par inicia uma matriz.
# As matrizes são usadas ciclicamente. Cada letra cifrada recebe a primeira
# letra da linha e o número da coluna. A numeração começa em 0.

import random
import re
import string
from pathlib import Path


ALFABETO = string.ascii_uppercase
TAMANHO_CHAVE = 16
QUANTIDADE_MATRIZES = 8
COLUNAS_MATRIZ = 0


def normalizar_chave(chave: str) -> str:
    chave = chave.upper().replace(" ", "")
    return "".join(letra for letra in chave if letra in ALFABETO)


def validar_chave(chave: str) -> str:
    chave = normalizar_chave(chave)
    if len(chave) != TAMANHO_CHAVE:
        raise ValueError("A chave deve conter exatamente 16 letras.")
    return chave


def gerar_chave(tamanho: int = TAMANHO_CHAVE, alfabeto: str = ALFABETO) -> str:
    if tamanho <= 0:
        raise ValueError("O tamanho da chave deve ser maior que zero.")
    if tamanho > len(alfabeto):
        raise ValueError("O tamanho da chave não pode exceder o tamanho do alfabeto.")

    letras = list(alfabeto)
    random.shuffle(letras)
    return "".join(letras[:tamanho])


def validar_caminho_txt(caminho: str) -> Path:
    arquivo = Path(caminho.strip())
    if arquivo.suffix.lower() != ".txt":
        raise ValueError("O arquivo deve ter a extensão .txt.")
    return arquivo


def gerar_caminho_saida(caminho: str, sufixo: str) -> Path:
    entrada = validar_caminho_txt(caminho)
    return entrada.with_name(f"{entrada.stem}_{sufixo}.txt")


def montar_matriz(chave: str, cols: int = COLUNAS_MATRIZ):
    chave = normalizar_chave(chave)
    if len(chave) != 2:
        raise ValueError("Cada matriz deve ser criada a partir de um par de letras.")
    if chave[0] == chave[1]:
        raise ValueError("As duas letras de uma matriz devem ser diferentes.")

    inicio = ALFABETO.index(chave[0])
    fim = ALFABETO.index(chave[1])
    quantidade_linhas = (fim - inicio) % len(ALFABETO) + 1
    rotulo_linhas = [
        ALFABETO[(inicio + indice) % len(ALFABETO)]
        for indice in range(quantidade_linhas)
    ]
    sequencia = [
        ALFABETO[(inicio + indice) % len(ALFABETO)]
        for indice in range(len(ALFABETO))
    ]

    matriz = [
        sequencia[indice::quantidade_linhas]
        for indice in range(quantidade_linhas)
    ]
    posicoes = {
        letra: (linha_index, coluna_index)
        for linha_index, linha in enumerate(matriz)
        for coluna_index, letra in enumerate(linha)
    }

    return matriz, posicoes


def montar_matrizes(chave: str, cols: int = COLUNAS_MATRIZ):
    chave = validar_chave(chave)
    return [
        montar_matriz(chave[indice : indice + 2], cols)
        for indice in range(0, TAMANHO_CHAVE, 2)
    ]


def embaralhar_mensagem(
    mensagem: str, chave: str, cols: int = COLUNAS_MATRIZ
):
    mensagem = mensagem.upper()
    matrizes = montar_matrizes(chave, cols)

    resultado = []
    indice_letra = 0
    for letra in mensagem:
        if letra in ALFABETO:
            matriz, posicoes = matrizes[indice_letra % QUANTIDADE_MATRIZES]
            lin, col = posicoes[letra]
            linha_label = matriz[lin][0]
            resultado.append(f"{linha_label}{col}")
            indice_letra += 1
        else:
            resultado.append(letra)

    return "".join(resultado)


def traduzir_mensagem(
    mensagem_criptografada: str, chave: str, cols: int = COLUNAS_MATRIZ
):
    """Descriptografa uma mensagem produzida por embaralhar_mensagem."""
    matrizes = montar_matrizes(chave, cols)
    padrao = re.finditer(r"([A-Z])([0-9]+)", mensagem_criptografada.upper())

    decodificada = []
    fim_anterior = 0
    indice_letra = 0
    for correspondencia in padrao:
        trecho = mensagem_criptografada[fim_anterior : correspondencia.start()]
        if re.search(r"[A-Z0-9]", trecho.upper()):
            raise ValueError("Texto cifrado contém um bloco inválido.")
        decodificada.append(trecho)
        letra_linha, coluna_texto = correspondencia.groups()
        coluna = int(coluna_texto)
        matriz, _ = matrizes[indice_letra % QUANTIDADE_MATRIZES]

        linha_index = next(
            (indice for indice, linha in enumerate(matriz) if linha[0] == letra_linha),
            None,
        )
        if linha_index is None:
            raise ValueError(f"Linha '{letra_linha}' não encontrada na matriz.")

        if coluna >= len(matriz[linha_index]):
            raise ValueError(
                f"Coluna inválida para a linha '{letra_linha}': {coluna}"
            )

        decodificada.append(matriz[linha_index][coluna])
        fim_anterior = correspondencia.end()
        indice_letra += 1

    trecho = mensagem_criptografada[fim_anterior:]
    if re.search(r"[A-Z0-9]", trecho.upper()):
        raise ValueError("Texto cifrado termina com um bloco inválido.")
    decodificada.append(trecho)

    return "".join(decodificada)


def ler_arquivo(caminho: str) -> str:
    """Lê o conteúdo de um arquivo .txt."""
    with open(caminho, "r", encoding="utf-8") as arquivo:
        return arquivo.read()


def salvar_arquivo(caminho: str, conteudo: str) -> None:
    """Salva o conteúdo em um arquivo .txt."""
    with open(caminho, "w", encoding="utf-8") as arquivo:
        arquivo.write(conteudo)


def processar_arquivo_criptografar(arquivo_entrada: str, arquivo_saida: str, chave: str) -> str:
    """Lê a mensagem de um arquivo, cifra e grava em outro arquivo."""
    validar_caminho_txt(arquivo_entrada)
    validar_caminho_txt(arquivo_saida)
    mensagem = ler_arquivo(arquivo_entrada)
    resultado = embaralhar_mensagem(mensagem, chave)
    salvar_arquivo(arquivo_saida, resultado)
    return resultado


def processar_arquivo_descriptografar(arquivo_entrada: str, arquivo_saida: str, chave: str) -> str:
    """Lê uma mensagem cifrada de um arquivo, decifra e grava em outro arquivo."""
    validar_caminho_txt(arquivo_entrada)
    validar_caminho_txt(arquivo_saida)
    mensagem = ler_arquivo(arquivo_entrada)
    resultado = traduzir_mensagem(mensagem, chave)
    salvar_arquivo(arquivo_saida, resultado)
    return resultado


if __name__ == "__main__":
    print("=== Cifra de matrizes ===")
    print("1 - Gerar chave")
    print("2 - Criptografar arquivo txt")
    print("3 - Descriptografar arquivo txt")

    escolha = input("Escolha uma opção: ").strip()

    if escolha == "1":
        chave = gerar_chave()
        print(f"Chave gerada: {chave}")

    elif escolha == "2":
        entrada = validar_caminho_txt(input("Arquivo de entrada (.txt): "))
        chave = gerar_chave()
        saida = gerar_caminho_saida(str(entrada), "criptografado")
        resultado = processar_arquivo_criptografar(str(entrada), str(saida), chave)
        print(f"Chave gerada: {chave}")
        print("Mensagem cifrada salva em:", saida)
        print(resultado)

    elif escolha == "3":
        chave = input("Digite a chave: ").strip()
        entrada = validar_caminho_txt(input("Arquivo cifrado (.txt): "))
        saida = gerar_caminho_saida(str(entrada), "descriptografado")
        resultado = processar_arquivo_descriptografar(str(entrada), str(saida), chave)
        print("Mensagem original salva em:", saida)
        print(resultado)

    else:
        print("Opção inválida.")
