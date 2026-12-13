# ComputacaoParalelaEDistribuida

Total de arquivos de programacao neste ramo: 23

## Subpastas

- Comunicacao entre processos: 13 arquivo(s) de programacao (Jogo da Vida serial x MPI, com analise de speedup)
- JogoForca: 10 arquivo(s) de programacao (sockets TCP)

## O que cada codigo faz

### Comunicacao entre processos/jogo_da_vida

- life_common.h: funcoes compartilhadas (grade, regra do jogo e hash de verificacao).
- life_serial.c: versao serial, usada como referencia para o speedup.
- life_mpi.c: versao paralela com MPI, dividindo a grade em faixas horizontais e trocando bordas.
- scripts/check.sh: confere se a versao MPI gera a mesma grade que a serial.
- scripts/benchmark.sh: mede os tempos das versoes serial e MPI.
- scripts/analisa.py: calcula a tabela de speedup a partir das medicoes.
- scripts/animacao.sh e scripts/legendas.py: geram a animacao em GIF e suas legendas.
- scripts/lima_setup.sh e scripts/lima_sync.sh: criam os dois nos em VMs Lima e copiam o codigo para eles.

### Comunicacao entre processos/jogo_da_vida_entrega

- life_common.h, life_serial.c e life_mpi.c: versao entregue do trabalho.

### JogoForca

- server.c e client.c: servidor e cliente do jogo da forca multiplayer.
- Exemplo TCP: cliente e servidor TCP basicos.
- Sockets - Exemplos de Aula: exemplos de criacao, conexao, envio e recebimento com sockets.

### mergesort_paralel.zip

- Merge sort serial e paralelo (OpenMP) em C, com relatorio em PDF.
