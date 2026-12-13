#include <arpa/inet.h>
#include <ctype.h>
#include <netinet/in.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>

#define PADRAO_HOST "127.0.0.1"
#define PADRAO_PORTA "8080"
#define MAX_LINE 256

static int comando_valido(const char *linha) {
    char comando[MAX_LINE];
    char argumento[MAX_LINE];
    char extra[MAX_LINE];
    int partes = sscanf(linha, " %255s %255s %255s",
                         comando, argumento, extra);

    if (partes == 1) {
        return strcasecmp(comando, "SAIR") == 0;
    }
    if (partes != 2) {
        return 0;
    }
    if (strcasecmp(comando, "LETRA") == 0) {
        return strlen(argumento) == 1 &&
               isalpha((unsigned char)argumento[0]);
    }
    return strcasecmp(comando, "CHUTE") == 0;
}

static int conecta_servidor(const char *host, const char *porta){
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0){
        perror("socket");
        return -1;
    }

    struct sockaddr_in end;
    memset(&end, 0, sizeof(end));

    end.sin_family = AF_INET;
    int p = atoi(porta);
    end.sin_port = htons(p);
    if(inet_pton(AF_INET, host, &end.sin_addr) <= 0){
        perror("inet_pton");
        close(fd);
        return -1;
    }

    if(connect(fd, (struct sockaddr *) &end, sizeof(end)) < 0){
        perror("connect");
        close(fd);
        return -1;
    }
    return fd;

}

static void imprime_linha(const char *linha) {
    const char prefixo[] = "ESTADO palavra=";
    const char *inicio_palavra;
    const char *fim_palavra;

    if (strncmp(linha, prefixo, sizeof(prefixo) - 1) != 0) {
        printf("%s\n", linha);
        return;
    }

    inicio_palavra = linha + sizeof(prefixo) - 1;
    fim_palavra = strchr(inicio_palavra, ' ');
    if (fim_palavra == NULL) {
        printf("%s\n", linha);
        return;
    }

    printf("%s", prefixo);
    for (const char *caractere = inicio_palavra;
         caractere < fim_palavra;
         caractere++) {
        if (caractere != inicio_palavra) {
            putchar(' ');
        }
        putchar(*caractere);
    }
    printf("%s\n", fim_palavra);
}

int main (int argc, char **argv){

    int fd = conecta_servidor(PADRAO_HOST, PADRAO_PORTA);
    fd_set conjunto;

    char acum[1024];
    size_t acum_len = 0;

    if(fd < 0){
        perror("select");
        return -1;
    }

    while(1){
        FD_ZERO(&conjunto);
        FD_SET(STDIN_FILENO, &conjunto);
        FD_SET(fd, &conjunto);
        int maior = fd > STDIN_FILENO ? fd : STDIN_FILENO;
        select(maior + 1, &conjunto, NULL, NULL, NULL);

        if(FD_ISSET(fd, &conjunto)){
            char buffer[MAX_LINE];
            ssize_t n = recv(fd, buffer, sizeof(buffer) - 1, 0);
            if(n <= 0){
                break;
            }
            buffer[n] = '\0';

            if(acum_len + n >= sizeof(acum)){
                fprintf(stderr, "Buffer overflow\n");
                break;
            }
            memcpy(acum + acum_len, buffer, n + 1);
            acum_len += n;
            char *inicio = acum, *fim;
            while((fim = strchr(inicio, '\n')) != NULL){
                *fim = '\0';
                imprime_linha(inicio);
                if(strncmp(inicio, "FIM ", 4) == 0){
                    close(fd);
                    return 0;
                }
                inicio = fim + 1;
            }
            acum_len = strlen(inicio);
            memmove(acum, inicio, acum_len + 1);
        }

        if(FD_ISSET(STDIN_FILENO, &conjunto)){
            char buffer[MAX_LINE];
            if(fgets(buffer, sizeof(buffer), stdin) == NULL){
                break;
            }
            if(!comando_valido(buffer)){
                fprintf(stderr,
                        "Comando invalido. Use LETRA <a>, CHUTE <palavra> ou SAIR.\n");
                continue;
            }
            send(fd, buffer, strlen(buffer), 0);
        }
    }

    close(fd);
}