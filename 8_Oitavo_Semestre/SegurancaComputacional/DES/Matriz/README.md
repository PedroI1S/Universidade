# Cifra de matrizes

Cada par de letras da chave determina uma matriz, de variados tamanhos.
Por exemplo, `ADNVXD...` seria representada por:

```text
AD =
A B C D
E F G H
I J K L
M N O P
Q R S T
U V W X
Y Z 

NV =
N O P Q R S T U V
W X Y Z A B C D E
F G H I J K L M

XD =
X Y Z A B C D
E F G H I J K
L M N O P Q R
S T U V W X
```

As matrizes são selecionadas ciclicamente. A mensagem é cifrada usando as
matrizes selecionadas, sendo cada letra da mensagem substituída pela letra
correspondente à linha da matriz e pelo número correspondente à coluna.

Os índices das colunas começam em `0`. Portanto, em uma matriz `AB`:

```text
A = A C E G I K M O Q S U W Y
B = B D F H J L N P R T V X Z
```

`Z` seria representado por `B12`.

Por exemplo, usando as matrizes acima, teríamos:

```text
Cifra
C0O3Y2B4R2
```

Uma chave de 16 letras forma oito pares, e as matrizes são usadas em sequência:
depois da oitava matriz, a próxima letra volta a usar a primeira. Espaços,
pontuação e quebras de linha não participam da contagem e são preservados.

## Como usar

### Pelo terminal

Execute o programa com:

```bash
python3 cripto.py
```

O programa apresenta estas opções:

```text
1 - Gerar chave
2 - Criptografar arquivo txt
3 - Descriptografar arquivo txt
```

Todas as operações usam arquivos `.txt`.

Na opção `1`, o programa gera uma chave aleatória com 16 letras.

Na opção `2`, informe somente o arquivo `.txt` de entrada. O programa gera
automaticamente uma chave de 16 letras e cria o arquivo
`nome_criptografado.txt` na mesma pasta. Guarde a chave exibida, pois ela será
necessária para decifrar o arquivo.

Na opção `3`, informe a chave usada na cifragem e somente o arquivo `.txt`
cifrado. O programa cria automaticamente o arquivo
`nome_descriptografado.txt` na mesma pasta.

### Usando como módulo Python

```python
from cripto import embaralhar_mensagem, traduzir_mensagem

chave = "ABCDEFGHIJKLMNOP"
mensagem = "AMO TESTE!"

cifrada = embaralhar_mensagem(mensagem, chave)
original = traduzir_mensagem(cifrada, chave)

print("Cifrada:", cifrada)
print("Original:", original)
```

Para gerar uma chave aleatória:

```python
from cripto import gerar_chave

chave = gerar_chave()
print(chave)
```

Como melhoria futura, seria possível implementar a tabela ASCII inteira para
representar mais caracteres e tornar o comportamento mais consistente fora do
alfabeto A-Z.
