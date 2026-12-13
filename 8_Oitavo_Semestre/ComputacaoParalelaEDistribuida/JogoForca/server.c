#include <arpa/inet.h>
#include <ctype.h>
#include <errno.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>

#define PORTA 8080
#define MAX_CLIENTS 10
#define MAX_WORD 100
#define MAX_LINE 256
#define INPUT_BUFFER 1024
#define INITIAL_LIVES 3

typedef struct {
    int fd;
    int id;
    int vidas;
    int eliminado;
    int usado;
    char entrada[INPUT_BUFFER];
    size_t entrada_len;
} Player;

typedef struct {
    char palavra_secreta[MAX_WORD];
    char palavra_atual[MAX_WORD];
    char letras_tentadas[27]; /* 26 letras + '\0'. */
    int turno;                /* indice no vetor de jogadores. */
    int encerrada;
    int vencedor;             /* id do jogador ou 0 quando a mesa vence. */
} Game;

static void envia(Player *p, const char *mensagem) {
    if (p->usado) {
        /* MSG_NOSIGNAL evita que um cliente desconectado derrube o processo. */
        (void)send(p->fd, mensagem, strlen(mensagem), MSG_NOSIGNAL);
    }
}

static void envia_todos(Player jogadores[], const char *mensagem) {
    for (int i = 0; i < MAX_CLIENTS; i++) {
        envia(&jogadores[i], mensagem);
    }
}

static int jogador_ativo(const Player *p) {
    return p->usado && !p->eliminado;
}

static int ha_jogadores_ativos(Player jogadores[]) {
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (jogador_ativo(&jogadores[i])) {
            return 1;
        }
    }
    return 0;
}

static int palavra_completa(const Game *jogo) {
    return strcmp(jogo->palavra_atual, jogo->palavra_secreta) == 0;
}

static int letra_ja_tentada(const Game *jogo, char letra) {
    return strchr(jogo->letras_tentadas, letra) != NULL;
}

static void mostra_estado(Player jogadores[], const Game *jogo) {
    char mensagem[MAX_LINE];

    snprintf(mensagem, sizeof(mensagem), "ESTADO palavra=%s tentadas=%s\n",
             jogo->palavra_atual, jogo->letras_tentadas[0] ?
             jogo->letras_tentadas : "-");
    envia_todos(jogadores, mensagem);

    /*
     * Placar da mesa: "JOGADORES id:vidas:estado ...". Com no maximo
     * MAX_CLIENTS jogadores a linha tem ~160 bytes e cabe em MAX_LINE.
     */
    int usado = snprintf(mensagem, sizeof(mensagem), "JOGADORES");
    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (jogadores[i].usado) {
            usado += snprintf(mensagem + usado, sizeof(mensagem) - (size_t)usado,
                              " %d:%d:%s", jogadores[i].id, jogadores[i].vidas,
                              jogadores[i].eliminado ? "eliminado" : "ativo");
        }
    }
    snprintf(mensagem + usado, sizeof(mensagem) - (size_t)usado, "\n");
    envia_todos(jogadores, mensagem);

    if (!jogo->encerrada && jogador_ativo(&jogadores[jogo->turno])) {
        snprintf(mensagem, sizeof(mensagem), "TURNO jogador=%d vidas=%d\n",
                 jogadores[jogo->turno].id, jogadores[jogo->turno].vidas);
        envia_todos(jogadores, mensagem);
    }
}

static int proximo_turno(Player jogadores[], int atual) {
    for (int passo = 1; passo <= MAX_CLIENTS; passo++) {
        int candidato = (atual + passo) % MAX_CLIENTS;
        if (jogador_ativo(&jogadores[candidato])) {
            return candidato;
        }
    }
    return -1;
}

static void encerra_jogo(Player jogadores[], Game *jogo, int vencedor) {
    char mensagem[MAX_LINE];

    jogo->encerrada = 1;
    jogo->vencedor = vencedor;
    if (vencedor == 0) {
        snprintf(mensagem, sizeof(mensagem),
                 "FIM mesa venceu: todos os jogadores foram eliminados. palavra=%s\n",
                 jogo->palavra_secreta);
    } else {
        snprintf(mensagem, sizeof(mensagem),
                 "FIM jogador=%d venceu. palavra=%s\n",
                 vencedor, jogo->palavra_secreta);
    }
    envia_todos(jogadores, mensagem);
}

static void elimina_se_necessario(Player jogadores[], Game *jogo, int indice) {
    char mensagem[MAX_LINE];

    if (jogadores[indice].vidas <= 0) {
        jogadores[indice].eliminado = 1;
        envia(&jogadores[indice], "VOCE foi eliminado e nao jogara mais.\n");
        snprintf(mensagem, sizeof(mensagem), "EVENTO jogador=%d eliminado.\n",
                 jogadores[indice].id);
        envia_todos(jogadores, mensagem);
        if (!ha_jogadores_ativos(jogadores)) {
            encerra_jogo(jogadores, jogo, 0);
        }
    }
}

static int trata_letra(Player jogadores[], Game *jogo, int indice, char letra) {
    int acertou = 0;
    char mensagem[MAX_LINE];

    if (!isalpha((unsigned char)letra)) {
        envia(&jogadores[indice], "ERRO a tentativa deve ser uma letra.\n");
        return 0;
    }
    letra = (char)tolower((unsigned char)letra);
    if (letra_ja_tentada(jogo, letra)) {
        envia(&jogadores[indice], "ERRO essa letra ja foi tentada.\n");
        return 0;
    }

    size_t usadas = strlen(jogo->letras_tentadas);
    jogo->letras_tentadas[usadas] = letra;
    jogo->letras_tentadas[usadas + 1] = '\0';

    for (size_t i = 0; jogo->palavra_secreta[i] != '\0'; i++) {
        if (jogo->palavra_secreta[i] == letra) {
            jogo->palavra_atual[i] = letra;
            acertou = 1;
        }
    }

    if (acertou) {
        snprintf(mensagem, sizeof(mensagem), "EVENTO letra correta: jogador=%d letra=%c\n",
                 jogadores[indice].id, letra);
        envia_todos(jogadores, mensagem);
    } else {
        jogadores[indice].vidas--;
        snprintf(mensagem, sizeof(mensagem),
                 "EVENTO letra incorreta: jogador=%d letra=%c vidas=%d\n",
                 jogadores[indice].id, letra, jogadores[indice].vidas);
        envia_todos(jogadores, mensagem);
        elimina_se_necessario(jogadores, jogo, indice);
    }

    if (!jogo->encerrada && palavra_completa(jogo)) {
        encerra_jogo(jogadores, jogo, jogadores[indice].id);
    }
    return 1;
}

static int trata_chute(Player jogadores[], Game *jogo, int indice, const char *chute) {
    char normalizado[MAX_WORD];
    char mensagem[MAX_LINE];
    size_t tamanho = strlen(chute);

    if (tamanho == 0 || tamanho >= sizeof(normalizado)) {
        envia(&jogadores[indice], "ERRO chute vazio ou grande demais.\n");
        return 0;
    }
    for (size_t i = 0; i < tamanho; i++) {
        normalizado[i] = (char)tolower((unsigned char)chute[i]);
    }
    normalizado[tamanho] = '\0';

    if (strcmp(normalizado, jogo->palavra_secreta) == 0) {
        encerra_jogo(jogadores, jogo, jogadores[indice].id);
    } else {
        jogadores[indice].vidas--;
        snprintf(mensagem, sizeof(mensagem),
                 "EVENTO chute incorreto: jogador=%d palavra=%s vidas=%d\n",
                 jogadores[indice].id, normalizado, jogadores[indice].vidas);
        envia_todos(jogadores, mensagem);
        elimina_se_necessario(jogadores, jogo, indice);
    }
    return 1;
}

static void processa_linha(Player jogadores[], Game *jogo, int indice, char *linha) {
    char *comando;
    char *argumento;
    char *extra;
    int consumiu_turno = 0;

    while (*linha == ' ' || *linha == '\t') {
        linha++;
    }
    linha[strcspn(linha, "\r\n")] = '\0';
    comando = strtok(linha, " \t");
    argumento = strtok(NULL, " \t");
    extra = strtok(NULL, " \t");
    if (comando == NULL) {
        return;
    }
    if (jogo->encerrada) {
        return;
    }
    for (char *p = comando; *p != '\0'; p++) {
        *p = (char)toupper((unsigned char)*p);
    }
    if (!jogo->encerrada && indice != jogo->turno &&
        strcmp(comando, "SAIR") != 0) {
        envia(&jogadores[indice], "ERRO aguarde a sua vez.\n");
        return;
    }
    if (strcmp(comando, "LETRA") == 0 && argumento != NULL && extra == NULL &&
        argumento[1] == '\0') {
        consumiu_turno = trata_letra(jogadores, jogo, indice, argumento[0]);
    } else if (strcmp(comando, "CHUTE") == 0 && argumento != NULL &&
               extra == NULL) {
        consumiu_turno = trata_chute(jogadores, jogo, indice, argumento);
    } else if (strcmp(comando, "SAIR") == 0 && argumento == NULL) {
        jogadores[indice].eliminado = 1;
        envia(&jogadores[indice], "OK participacao encerrada.\n");
        consumiu_turno = 1;
        if (!ha_jogadores_ativos(jogadores)) {
            encerra_jogo(jogadores, jogo, 0);
        }
    } else {
        envia(&jogadores[indice],
              "ERRO use LETRA <a>, CHUTE <palavra> ou SAIR.\n");
    }

    if (!jogo->encerrada && consumiu_turno && indice == jogo->turno) {
        int proximo = proximo_turno(jogadores, indice);
        if (proximo >= 0) {
            jogo->turno = proximo;
            mostra_estado(jogadores, jogo);
        }
    }
}

static void remove_jogador(Player jogadores[], Game *jogo, int indice) {
    if (!jogadores[indice].usado) {
        return;
    }
    close(jogadores[indice].fd);
    jogadores[indice].usado = 0;
    jogadores[indice].eliminado = 1;
    if (!jogo->encerrada && !ha_jogadores_ativos(jogadores)) {
        encerra_jogo(jogadores, jogo, 0);
    } else if (!jogo->encerrada && indice == jogo->turno) {
        jogo->turno = proximo_turno(jogadores, indice);
        if (jogo->turno >= 0) {
            mostra_estado(jogadores, jogo);
        }
    }
}

static int le_dados(Player jogadores[], Game *jogo, int indice) {
    Player *jogador = &jogadores[indice];
    char buffer[256];
    ssize_t recebidos = recv(jogador->fd, buffer, sizeof(buffer) - 1, 0);

    if (recebidos <= 0) {
        return 0;
    }
    buffer[recebidos] = '\0';
    if (jogador->entrada_len + (size_t)recebidos >= sizeof(jogador->entrada)) {
        envia(jogador, "ERRO linha grande demais.\n");
        return 1;
    }
    memcpy(jogador->entrada + jogador->entrada_len, buffer, (size_t)recebidos + 1);
    jogador->entrada_len += (size_t)recebidos;

    char *inicio = jogador->entrada;
    char *fim;
    while ((fim = strchr(inicio, '\n')) != NULL) {
        *fim = '\0';
        processa_linha(jogadores, jogo, indice, inicio);
        inicio = fim + 1;
    }
    jogador->entrada_len = strlen(inicio);
    memmove(jogador->entrada, inicio, jogador->entrada_len + 1);
    return 1;
}

static void inicializa_jogo(Game *jogo, const char *palavra) {
    strncpy(jogo->palavra_secreta, palavra, MAX_WORD - 1);
    jogo->palavra_secreta[MAX_WORD - 1] = '\0';
    for (size_t i = 0; jogo->palavra_secreta[i] != '\0'; i++) {
        jogo->palavra_secreta[i] =
            (char)tolower((unsigned char)jogo->palavra_secreta[i]);
    }
    for (size_t i = 0; jogo->palavra_secreta[i] != '\0'; i++) {
        jogo->palavra_atual[i] = isalpha((unsigned char)jogo->palavra_secreta[i])
            ? '_' : jogo->palavra_secreta[i];
    }
    jogo->palavra_atual[strlen(jogo->palavra_secreta)] = '\0';
    jogo->letras_tentadas[0] = '\0';
    jogo->turno = -1;
    jogo->encerrada = 0;
    jogo->vencedor = -1;
}

int main(int argc, char **argv) {
    const char *palavra = argc > 1 ? argv[1] : "inventum";
    Player jogadores[MAX_CLIENTS] = {0};
    Game jogo;
    fd_set leitura;

    //variaveis
    int socket_desc, conexao, c;
    struct sockaddr_in server, client;
    char *mensagem;

    // destinado a armazenar o IP e porta do cliente
    char *client_ip;
    int client_port;

    if (strlen(palavra) == 0 || strlen(palavra) >= MAX_WORD) {
        fprintf(stderr, "A palavra deve ter entre 1 e %d caracteres.\n", MAX_WORD - 1);
        return EXIT_FAILURE;
    }
    inicializa_jogo(&jogo, palavra);
    signal(SIGPIPE, SIG_IGN);

    /*********************************************************/
    //Passo 1: Criar o socket servidor
    // AF_INET = ARPA INTERNET PROTOCOLS
    // SOCK_STREAM = TCP
    // 0 = protocolo IP
    socket_desc = socket(AF_INET, SOCK_STREAM, 0);
    if (socket_desc == -1) {
        printf("Nao foi possivel criar o socket\n");
        return -1;
    }

    // Permite reutilizar a porta logo apos reiniciar o servidor
    int reutilizavel = 1;
    setsockopt(socket_desc, SOL_SOCKET, SO_REUSEADDR, &reutilizavel, sizeof(reutilizavel));

    // Associar (bind) o socket a todos IPs locais
    // e a PORTA ESPECIFICA para os clientes se conectarem
    server.sin_family = AF_INET;         // AF_INET = ARPA INTERNET PROTOCOLS
    server.sin_addr.s_addr = INADDR_ANY; // Obtem IP do S.O.
    server.sin_port = htons(PORTA);

    if (bind(socket_desc, (struct sockaddr *)&server, sizeof(server)) < 0) {
        puts("Erro ao fazer bind!!! \n");
        close(socket_desc);
        return -1;
    }
    puts("Bind efetuado com sucesso!!! \n");

    // Passo 2: aguarda por conexoes de clientes
    // O segundo parametro indica quantas conexoes podem aguardar no buffer
    listen(socket_desc, MAX_CLIENTS);
    /*********************************************************/

    puts("Aguardando por conexoes...");
    c = sizeof(struct sockaddr_in);
    while (1) {
        FD_ZERO(&leitura);
        FD_SET(socket_desc, &leitura);
        int maior_fd = socket_desc;
        for (int i = 0; i < MAX_CLIENTS; i++) {
            if (jogadores[i].usado) {
                FD_SET(jogadores[i].fd, &leitura);
                if (jogadores[i].fd > maior_fd) {
                    maior_fd = jogadores[i].fd;
                }
            }
        }
        if (select(maior_fd + 1, &leitura, NULL, NULL, NULL) < 0) {
            if (errno == EINTR) {
                continue;
            }
            perror("select");
            break;
        }

        if (FD_ISSET(socket_desc, &leitura)) {
            conexao = accept(socket_desc, (struct sockaddr *)&client, (socklen_t *)&c);
            int vaga = -1;
            for (int i = 0; i < MAX_CLIENTS; i++) {
                if (!jogadores[i].usado) {
                    vaga = i;
                    break;
                }
            }
            if (conexao >= 0) {
                //Passo 3: realizar a comunicacao
                // pegando IP e porta do cliente
                client_ip = inet_ntoa(client.sin_addr);
                client_port = ntohs(client.sin_port);
                printf("Cliente conectou: %s : [ %d ]\n", client_ip, client_port);
            }

            if (conexao < 0) {
                perror("Erro ao receber conexao\n");
            } else if (jogo.encerrada) {
                mensagem = "ERRO a partida ja foi encerrada.\n";
                send(conexao, mensagem, strlen(mensagem), MSG_NOSIGNAL);
                close(conexao);
            } else if (vaga < 0) {
                mensagem = "ERRO mesa cheia.\n";
                send(conexao, mensagem, strlen(mensagem), MSG_NOSIGNAL);
                close(conexao);
            } else {
                Player *novo = &jogadores[vaga];
                novo->fd = conexao;
                novo->id = vaga + 1;
                novo->vidas = INITIAL_LIVES;
                novo->eliminado = 0;
                novo->usado = 1;
                novo->entrada_len = 0;
                if (jogo.turno < 0) {
                    jogo.turno = vaga;
                }
                char boas_vindas[MAX_LINE];
                snprintf(boas_vindas, sizeof(boas_vindas),
                         "OK conectado ao jogo da forca. jogador=%d\n", novo->id);
                envia(novo, boas_vindas);
                envia(novo, "Comandos: LETRA <a>, CHUTE <palavra>, SAIR\n");
                mostra_estado(jogadores, &jogo);
            }
        }

        for (int i = 0; i < MAX_CLIENTS; i++) {
            if (jogadores[i].usado && FD_ISSET(jogadores[i].fd, &leitura)) {
                if (!le_dados(jogadores, &jogo, i)) {
                    remove_jogador(jogadores, &jogo, i);
                }
            }
        }
    }

    for (int i = 0; i < MAX_CLIENTS; i++) {
        if (jogadores[i].usado) {
            close(jogadores[i].fd);
        }
    }
    close(socket_desc);
    return EXIT_SUCCESS;
}
