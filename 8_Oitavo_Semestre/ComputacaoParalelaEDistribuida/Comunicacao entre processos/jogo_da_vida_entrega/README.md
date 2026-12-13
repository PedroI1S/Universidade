# Jogo da Vida de Conway: serial × MPI

Simulação do Jogo da Vida em uma grade N × N, com uma versão serial e uma
paralela em MPI. A comunicação de dados usa apenas `MPI_Send`/`MPI_Recv`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `life_serial.c` | Versão serial (referência de tempo e de resultado) |
| `life_mpi.c` | Versão MPI: distribuição, troca de bordas e coleta |
| `life_common.h` | Grade inicial, regra do jogo, hash de verificação e gravação de quadros |
| `Makefile` | `make`, `make run-serial`, `make run-mpi`, `make check` |
| `hosts_lima.txt` | Hostfile dos dois nós usados nas medições |
| `Speed-up-LibreOffice.ods` | Tabelas e gráficos de speedup: 1 nó, 2 nós e comparação |
| `resultados/animacao.gif` | Grade inteira com as faixas de cada processo e zoom na fronteira entre dois processos |

## Compilar e executar

```bash
make                                         # compila as duas versões
./build/life_serial -n 16384 -g 800          # serial
mpirun -np 4 ./build/life_mpi -n 16384 -g 800
make check                                   # serial e MPI (1 a 8 processos) dão o mesmo hash?
```

Requer Open MPI (`brew install open-mpi` ou `sudo apt install openmpi-bin libopenmpi-dev`).

| Opção | Significado | Padrão |
|---|---|---|
| `-n` | lado da grade | 2048 |
| `-g` | gerações | 500 |
| `-s` | semente da grade inicial | 42 |
| `-d` | % de células vivas no início | 30 |
| `-o pasta -e k` | salva um quadro PPM a cada `k` gerações | desligado |

Para uma demonstração rápida: `-n 8192 -g 200`.

## Decomposição

Paralelismo de dados (decomposição de domínio, modelo SPMD): a grade é dividida
em **faixas horizontais de linhas**, uma por processo. Com N linhas e P
processos, cada um recebe `N/P` linhas; os `N % P` primeiros recebem uma a mais.

Cada faixa guarda **2 linhas fantasma** com a borda dos vizinhos de cima e de
baixo. Como C armazena a matriz por linhas, cada borda é contígua e vai em um
único `MPI_Send`.

As gerações são sequenciais (a geração k+1 depende da k); o paralelismo está
dentro de cada geração, onde todas as células são independentes.

## Comunicação

1. **Distribuição:** o rank 0 gera a grade e envia a faixa de cada processo.
2. **Troca de bordas, a cada geração:** cada processo envia sua primeira linha
   ao vizinho de cima e a última ao de baixo, e recebe as linhas fantasma.
   Para evitar deadlock, ranks pares fazem `Send` e depois `Recv`; ímpares
   fazem `Recv` e depois `Send`.
3. **Coleta:** cada processo envia sua faixa final ao rank 0, que calcula o
   hash. Os tempos também vão ao rank 0, que reporta o do processo mais lento.

A única chamada coletiva é um `MPI_Barrier` para sincronizar o início da medição.

## Verificação

A grade inicial é uma função determinística de (linha, coluna, semente), então
serial e MPI partem do mesmo estado. Ao final, os dois imprimem o número de
células vivas e um hash FNV-1a da grade; hashes iguais indicam grades idênticas.

## Execução em 2 nós

Medições feitas em duas VMs Lima (Ubuntu 24.04, 4 vCPUs e 3 GB cada, Open MPI
4.1.6), ligadas por TCP. O executável precisa estar no mesmo caminho nos dois
nós, com SSH sem senha do nó principal para o outro.

```bash
mpirun --hostfile hosts_lima.txt -np 8 ./build/life_mpi -n 16384 -g 800
```

Ajustes necessários em `~/.openmpi/mca-params.conf`:
`orte_keep_fqdn_hostnames = 1`, `btl_tcp_if_include = eth0`, `oob_tcp_if_include = eth0`.

Com o mapeamento padrão (blocos), os ranks 0–3 ficam no nó 1 e 4–7 no nó 2;
como as faixas são consecutivas, só a fronteira 3|4 passa pela rede.

## Resultados

Grade 16384 × 16384, 800 gerações, mediana de 3 execuções. Todas as execuções
produziram o mesmo hash da versão serial.

| Processos | 1 nó: tempo | speedup | eficiência | 2 nós: tempo | speedup | eficiência |
|---:|---:|---:|---:|---:|---:|---:|
| 1 (serial) | 55,48 s | 1,00 | 1,00 | 54,16 s | 1,00 | 1,00 |
| 2 | 28,16 s | 1,97 | 0,99 | 29,26 s | 1,85 | 0,93 |
| 4 | 16,71 s | 3,32 | 0,83 | 18,12 s | 2,99 | 0,75 |
| 6 | — | — | — | 17,13 s | 3,16 | 0,53 |
| 8 | — | — | — | 15,37 s | 3,52 | 0,44 |

| Comparação | Resultado |
|---|---|
| Melhor tempo, 1 nó (4 processos) | 16,71 s |
| Melhor tempo, 2 nós (8 processos) | 15,37 s (−8 %, 1,09× mais rápido) |
| 8 processos, ranks alternados entre os nós (7 fronteiras na rede) | 17,26 s (+12 % sobre blocos) |

Detalhes e gráficos em `Speed-up-LibreOffice.ods`.

**Análise:**
* Em 1 nó o speedup é próximo do ideal (3,32× com 4 processos): por geração,
  cada processo calcula milhões de células e troca só 2 linhas de 16 KB.
* Com o mesmo número de processos, 1 nó é mais rápido que 2 (+4 % a +8 % de
  tempo em 2 nós): a troca de bordas por TCP custa mais que por memória
  compartilhada.
* A distribuição dos ranks importa: em blocos, só uma fronteira cruza a rede.
* **Limitação:** as duas VMs rodam no mesmo computador e dividem processador e
  memória, então o segundo nó não acrescenta hardware. O experimento valida a
  execução distribuída e mede o custo da comunicação, mas o ganho de usar duas
  máquinas físicas não pode ser medido nesse ambiente.
