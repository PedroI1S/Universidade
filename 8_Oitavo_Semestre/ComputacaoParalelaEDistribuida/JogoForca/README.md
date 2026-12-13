# Jogo da Forca Multiplayer

Jogo da forca multiplayer em C usando sockets TCP. O servidor controla uma
partida compartilhada e os clientes se conectam para enviar tentativas.

## Requisitos

- macOS ou Linux
- GCC ou Clang
- Terminal

## Compilação

Na pasta do projeto, execute:

```bash
cc -Wall -Wextra -o server server.c
cc -Wall -Wextra -o client client.c
```

## Execução

### 1. Inicie o servidor

```bash
./server [palavra]
```

Se nenhuma palavra for informada, a palavra padrão será `inventum`.

Exemplo:

```bash
./server computador
```

O servidor escuta na porta `8080`.

### 2. Conecte um cliente

Em outro terminal, execute:

```bash
./client
```

O cliente se conecta ao servidor local (`127.0.0.1:8080`).

Para jogar com mais participantes, abra outros terminais e execute
`./client` em cada um. O servidor aceita até 10 clientes.

## Comandos

Digite os comandos no cliente:

```text
LETRA <letra>
CHUTE <palavra>
SAIR
```

Exemplos:

```text
LETRA a
CHUTE computador
SAIR
```

## Interface do cliente

O cliente redesenha a tela a cada atualização da partida: a forca (de acordo
com as suas vidas), a palavra, o alfabeto com as letras certas em verde e as
erradas em vermelho, o placar com as vidas de cada jogador, os últimos
eventos e um aviso quando é a sua vez. As cores são desativadas quando a
saída não é um terminal ou quando a variável `NO_COLOR` está definida.

### Versões disponíveis

| Arquivo | Descrição |
| --- | --- |
| `client_new.c` / `server_new.c` | Tabuleiro completo redesenhado a cada jogada. |
| `client_simple.c` | Cliente simples: cada mensagem vira uma linha colorida, sem redesenhar a tela. Funciona com `server_new` e `server_old`. |
| `client_old.c` / `server_old.c` | Versão original, que imprime o protocolo cru. |

```bash
cc -Wall -Wextra -o client_simple client_simple.c
```

Mensagens do servidor usadas pelo cliente:

```text
OK conectado ao jogo da forca. jogador=<id>
ESTADO palavra=<progresso> tentadas=<letras>
JOGADORES <id>:<vidas>:<ativo|eliminado> ...
TURNO jogador=<id> vidas=<n>
EVENTO letra correta: jogador=<id> letra=<c>
EVENTO letra incorreta: jogador=<id> letra=<c> vidas=<n>
EVENTO chute incorreto: jogador=<id> palavra=<chute> vidas=<n>
EVENTO jogador=<id> eliminado.
ERRO <motivo>
FIM jogador=<id> venceu. palavra=<palavra>
```

## Regras

Os jogadores jogam em turnos. Uma tentativa inválida ou uma letra já usada
não altera o turno. Cada jogador começa com 3 vidas.

## Encerrar

A partida termina quando um jogador acerta a palavra, quando todos os
jogadores são eliminados ou quando todos saem. Para encerrar o servidor,
pressione `Ctrl+C` no terminal em que ele está executando.
