# Jogo da Vida de Conway — Serial × MPI

Trabalho 4 de Computação Paralela e Distribuída: versão serial e paralela (MPI,
dados trocados só com `MPI_Send`/`MPI_Recv`) do Jogo da Vida, com análise de speedup.

**Objetivo:** mostrar como dividir a tarefa entre processos com MPI e como
acrescentar uma segunda máquina deixa a execução mais rápida. Os testes comparam
**1 nó (4 vCPUs)** com **2 nós (4 + 4 vCPUs)**, usando duas VMs Lima.
Tabelas e gráficos estão na planilha `../Speed-up-LibreOffice.ods`.

## Estrutura

| Arquivo | O que é |
|---|---|
| `life_common.h` | Grade, regra do jogo (`step`), grade inicial determinística, hash de verificação |
| `life_serial.c` | Versão serial (referência para o speedup) |
| `life_mpi.c` | Versão paralela: decomposição em faixas + troca de bordas |
| `Makefile` | `make`, `make check`, `make bench`, `make gif` |
| `scripts/check.sh` | Confere que MPI (1 a 8 processos) gera **exatamente** a mesma grade que o serial |
| `scripts/benchmark.sh` | Mede tempos e gera `resultados/speedup.csv` |
| `scripts/animacao.sh` | Gera `resultados/animacao.gif` com a grade do benchmark: faixas coloridas por processo + zoom na fronteira |
| `scripts/legendas.py` | Desenha as legendas do GIF (títulos, ranks, contador); só usa a biblioteca padrão do Python |
| `scripts/analisa.py` | Calcula speedup/eficiência a partir das medições (só biblioteca padrão) |
| `hosts.txt` | Hostfile de exemplo para rodar em duas máquinas físicas |
| `hosts_lima.txt` | Hostfile dos dois nós simulados com VMs Lima |
| `scripts/lima_setup.sh` | Cria e configura as VMs `no1` e `no2` (Open MPI, SSH, rede) |
| `scripts/lima_sync.sh` | Copia o código para as VMs e compila |
| `resultados_lima_1no/`, `resultados_lima_2nos/` | Medições (tabela `speedup.csv` e log) de 1 nó e de 2 nós |
| `resultados/animacao.gif` | Animação de 20 s (16384², 800 gerações): à esquerda a grade inteira, à direita um zoom 1:1 na fronteira entre dois processos, com legendas e contador de gerações |
| `../Speed-up-LibreOffice.ods` | Planilha: abas **1 nó - 4 vCPUs**, **2 nós - 4+4 vCPUs** e **Comparação** |

## Como rodar

```bash
brew install open-mpi        # (Linux: sudo apt install openmpi-bin libopenmpi-dev)
make                         # compila as duas versões
./build/life_serial -n 16384 -g 800                # ≈ 55 s nas VMs (serial ≥ 50 s)
mpirun -np 4 ./build/life_mpi -n 16384 -g 800
make check                   # serial e MPI produzem o mesmo hash?
N=16384 G=800 make bench     # tabela de speedup (resultados/speedup.csv)
make gif NP=4                # animação para a apresentação (≈ 40 s para gerar)
```

Parâmetros: `-n` lado da grade, `-g` gerações, `-s` semente, `-d` % de células
vivas no início, `-o pasta -e k` salva um quadro PPM a cada `k` gerações (cada faixa
colorida pelo processo dono). Grades maiores que 512 são reduzidas: o brilho de
cada pixel é a fração de células vivas no bloco, e um segundo quadro (`zoom_*.ppm`)
mostra 128 × 128 células em tamanho real na fronteira entre dois processos.

### Mudar parâmetros sem editar o código

Tamanho, gerações, semente e densidade vêm da linha de comando, então não é
preciso mexer no `.c` (nem recompilar) para mudar a simulação:

| Opção | O que muda | Exemplo |
|---|---|---|
| `-n` | lado da grade | `-n 8192` |
| `-g` | gerações | `-g 200` |
| `-s` | semente (outra grade inicial) | `-s 7` |
| `-d` | % de células vivas no início | `-d 50` |

Para uma demonstração ao vivo, use um tamanho menor que o do benchmark (que
leva ≈ 55 s no serial): `-n 8192 -g 200` roda em poucos segundos.

```bash
./build/life_serial -n 8192 -g 200 -s 7
mpirun -np 4 ./build/life_mpi -n 8192 -g 200 -s 7
```

Os dois imprimem o **mesmo hash**, e a versão MPI é mais rápida. Trocando a
semente (`-s 123`), o hash muda, mas serial e MPI continuam iguais entre si.

## O problema

Grade N×N de células vivas/mortas. A cada geração, toda célula olha seus 8
vizinhos: **nasce** com exatamente 3 vizinhos vivos e **sobrevive** com 2 ou 3.
O novo estado de cada célula depende só da vizinhança imediata, por isso o
problema se decompõe bem. Paralelizar envolve comunicação de verdade: as células
na fronteira entre dois processos precisam de dados do vizinho **a cada geração**.

## Decomposição: faixas horizontais

```
  grade N x N                       memória do rank 1
 +------------------+            +------------------+
 |     rank 0       |            | fantasma (cópia) | <- última linha do rank 0
 +------------------+            +------------------+
 |     rank 1       |   ====>    |  linhas reais    |
 +------------------+            |  do rank 1       |
 |     rank 2       |            +------------------+
 +------------------+            | fantasma (cópia) | <- primeira linha do rank 2
 |     rank 3       |            +------------------+
 +------------------+
```

* Cada processo recebe `N/P` linhas consecutivas. Os `N % P` primeiros recebem
  uma linha a mais, então funciona com qualquer número de processos.
* Cada faixa tem **2 linhas fantasma** (*ghost rows*) com a borda dos vizinhos.
  A grade também tem uma moldura lateral sempre morta, então o cálculo não tem
  nenhum `if` de borda.
* Faixas de linhas inteiras são **contíguas na memória** (C guarda por linha),
  então cada borda sai em **um único `MPI_Send`**, sem empacotar.
* Comunicação por processo por geração: 2 linhas (≈ 2·N bytes), independente de
  P. O cálculo é N²/P células, então com P fixo a razão
  **comunicação / cálculo ≈ 2P/N** cai conforme a grade cresce.

## Comunicação (dados só por ponto a ponto)

Todos os dados (grade, bordas, resultado, tempos, nomes dos hosts) trafegam por
`MPI_Send`/`MPI_Recv`. A única chamada coletiva é um `MPI_Barrier` antes de
iniciar o cronômetro, para todos começarem a medir juntos.

1. **Distribuição** (scatter manual): o rank 0 gera a grade e faz um
   `MPI_Send` da faixa de cada processo.
2. **Troca de bordas a cada geração** (`troca_bordas` em `life_mpi.c`):
   * minha 1ª linha real → vizinho de cima (`TAG_PARA_CIMA`);
   * minha última linha real → vizinho de baixo (`TAG_PARA_BAIXO`);
   * recebo nas linhas fantasma 0 e `rows+1`.

   **Evitando deadlock:** se todos fizessem `Send` primeiro, com mensagens
   grandes (sem buffer) todos ficariam esperando um `Recv` que nunca chega.
   Por isso processos **pares enviam e depois recebem**, e **ímpares recebem e
   depois enviam**. Assim, todo `Send` encontra um `Recv` do outro lado.
3. **Coleta** (gather manual): cada processo faz `MPI_Send` da sua faixa final
   ao rank 0, que calcula o hash e compara com o serial. Os tempos de cada
   processo também vão ao rank 0, que reporta o **máximo** (o processo mais
   lento define o tempo paralelo).

**Verificação:** a grade inicial é função só de (linha, coluna, semente), então
serial e MPI partem do mesmo estado. `make check` confirma o mesmo hash
FNV-1a da grade final para 1 a 8 processos.

## Ambiente: dois nós com VMs Lima

Para ter dois nós de verdade (dois sistemas operacionais, cada um com sua
memória, conversando só pela rede), foram criadas duas VMs Ubuntu 24.04 com
o [Lima](https://lima-vm.io):

| Nó | Nome na rede | IP | Recursos |
|---|---|---|---|
| `no1` (mestre) | `lima-no1.internal` | 192.168.104.6 | 4 vCPUs, 3 GiB |
| `no2` | `lima-no2.internal` | 192.168.104.5 | 4 vCPUs, 3 GiB |

As duas ficam na rede `lima:user-v2`: mesma sub-rede, DNS próprio, latência
≈ 0,6 ms. A comunicação entre os nós é **TCP**; dentro de um nó, o Open MPI
usa memória compartilhada.

### Montar o ambiente

```bash
brew install lima
./scripts/lima_setup.sh      # cria as VMs, instala Open MPI 4.1.6, SSH sem senha, compila
```

O script faz, em ordem: cria/inicia as VMs → instala `openmpi-bin`,
`libopenmpi-dev` e `clang` → grava `~/.openmpi/mca-params.conf` → gera uma
chave SSH em `no1` e autoriza em `no1` e `no2` → copia o projeto para
`~/jogo_da_vida` nas duas (mesmo caminho em todos os nós) e compila.

Três detalhes que precisaram de ajuste (bons para comentar na apresentação):
* O Open MPI encurta `lima-no2.internal` para `lima-no2`, que não resolve.
  Resolvido com `orte_keep_fqdn_hostnames = 1`, junto com
  `btl_tcp_if_include = eth0` e `oob_tcp_if_include = eth0` no `mca-params.conf`.
* O `mpicc` do Ubuntu usa **gcc**, e o serial era compilado com **clang**.
  O MPI com 1 processo ficava 26 % mais rápido que o serial só por causa do
  compilador. O Makefile agora faz `export OMPI_CC = $(CC)`, e as duas
  versões usam o mesmo compilador.
* O Lima gera **chaves de host SSH novas a cada boot** (e os IPs das VMs podem
  trocar). Depois de reiniciar, o `ssh` de `no1` para `no2` recusava a conexão
  ("REMOTE HOST IDENTIFICATION HAS CHANGED") e o `mpirun` não conseguia subir o
  daemon no outro nó. Como é uma rede privada de laboratório, o `~/.ssh/config`
  de `no1` não guarda as chaves desses hosts (`StrictHostKeyChecking no` e
  `UserKnownHostsFile /dev/null`), como o próprio Lima faz.

### Rodar (demonstração)

```bash
limactl shell no1
cd ~/jogo_da_vida
mpirun --hostfile hosts_lima.txt -np 8 ./build/life_mpi -n 16384 -g 800
```

Saída (o mapa de processos é montado com `MPI_Send` do nome de cada host para o rank 0):

```
MPI | 8 processos | N=16384 geracoes=800
  rank 0   em lima-no1               linhas      0..2047
  rank 1   em lima-no1               linhas   2048..4095
  rank 2   em lima-no1               linhas   4096..6143
  rank 3   em lima-no1               linhas   6144..8191
      ~~~~~~~~ fronteira 3|4 atravessa a rede ~~~~~~~~
  rank 4   em lima-no2               linhas   8192..10239
  ...
```

Benchmark (rodar dentro de `no1`; `NOS=2` põe metade dos ranks em cada nó):

```bash
N=16384 G=800 PROCS="1 2 4" OUT=resultados_lima_1no ./scripts/benchmark.sh
N=16384 G=800 PROCS="2 4 6 8" NOS=2 HOSTFILE=hosts_lima.txt OUT=resultados_lima_2nos ./scripts/benchmark.sh
```

## Resultados: 1 nó × 2 nós

N = 16384 (≈ 268 milhões de células), 800 gerações, mediana de 3 execuções.
O tamanho foi escolhido para a versão serial passar de 50 s (54–56 s nas VMs).
Todas as 27 execuções deram o mesmo hash da versão serial. O speedup de cada
cenário é calculado sobre o serial medido na mesma configuração de VM.

| Processos | 1 nó (4 vCPUs): tempo | speedup | eficiência | 2 nós (4+4 vCPUs): tempo | speedup | eficiência |
|---:|---:|---:|---:|---:|---:|---:|
| 1 (serial) | 55,48 s | 1,00 | 1,00 | 54,16 s | 1,00 | 1,00 |
| 2 | 28,16 s | 1,97 | 0,99 | 29,26 s | 1,85 | 0,93 |
| 4 | 16,71 s | 3,32 | 0,83 | 18,12 s | 2,99 | 0,75 |
| 6 | — | — | — | 17,13 s | 3,16 | 0,53 |
| 8 | — | — | — | 15,37 s | **3,52** | 0,44 |

**Ganho com a segunda máquina** (melhor tempo de cada cenário):

| | Processos | Tempo | Speedup |
|---|---:|---:|---:|
| 1 nó (4 vCPUs) | 4 | 16,71 s | 3,32 |
| 2 nós (4+4 vCPUs) | 8 | **15,37 s** | **3,52** |
| Ganho | | **−8 % de tempo** | **1,09× mais rápido** |

**Distribuição dos ranks entre os nós (8 processos):**

| Mapeamento | Fronteiras que cruzam a rede | Tempo |
|---|---:|---:|
| Blocos (`--map-by slot` / `ppr:4:node`): ranks 0–3 em no1, 4–7 em no2 | 1 de 7 | **15,37 s** |
| Alternado (`--map-by node`): 0,2,4,6 em no1, 1,3,5,7 em no2 | 7 de 7 | 17,26 s (+12 %) |

Tabelas e gráficos: abas **1 nó - 4 vCPUs**, **2 nós - 4+4 vCPUs** e
**Comparação** da planilha `../Speed-up-LibreOffice.ods`.

### Análise

* **Problema grande escala bem.** Em 1 nó, 2 processos dão 1,97× e 4 dão
  3,32× (eficiência 0,83). A troca de bordas é menos de 2 % do laço: por
  geração, cada processo calcula 16384 × 4096 células e troca só 2 linhas de
  16 KB. Com a grade de 4096 usada antes, 4 processos chegavam só a 2,14×; a
  razão comunicação/cálculo ≈ 2P/N cai quando N cresce.
* **A segunda máquina deixa mais rápido.** Com 8 processos em dois nós chega a
  3,52×: o tempo cai de 16,71 s para 15,37 s (1,09× mais rápido).
* **Por que o ganho é pequeno:** as duas VMs rodam no mesmo MacBook (M4: 4
  núcleos de desempenho + 6 de eficiência, um só barramento de memória). As 8
  vCPUs disputam a mesma banda de memória, e parte delas cai em núcleos de
  eficiência, mais lentos. Isso aparece na troca de bordas: com 4 processos ela
  leva 0,86 s, com 6–8 sobe para 1,9–2,5 s. A latência da rede explica só
  ≈ 0,5 s (800 trocas × 0,6 ms); o resto é espera pelos processos mais lentos.
* **A rede tem custo.** Com o mesmo número de processos, 1 nó é mais rápido:
  +4 % de tempo em 2 nós com 2 processos e +8 % com 4. A troca de bordas pela
  memória compartilhada custa microssegundos; por TCP entre as VMs, ≈ 0,6 ms.
  O ganho vem de a segunda máquina permitir **usar mais processos**.
* **A distribuição dos ranks importa.** Como as faixas são consecutivas,
  colocar ranks vizinhos na mesma máquina deixa só uma fronteira na rede. Com
  os ranks alternados, todas as fronteiras passam pela rede e o tempo sobe 12 %.
* **Limitação do experimento:** em duas máquinas físicas, cada nó teria os
  próprios núcleos e a própria memória, e o ganho da segunda máquina tende a
  ser bem maior. A latência de uma rede real (≈ 0,1–1 ms) fica na mesma faixa
  da rede virtual.

## Execução em duas máquinas físicas

1. **As duas máquinas** precisam do mesmo Open MPI (ex.: 5.0.x) e do projeto
   compilado **no mesmo caminho** (ex.: `~/jogo_da_vida`). Compile em cada uma
   (`make`), principalmente se uma for Mac e a outra Linux.
2. **SSH sem senha** da máquina principal para a outra:
   ```bash
   ssh-keygen -t ed25519        # se ainda não tiver chave
   ssh-copy-id usuario@IP_DO_OUTRO
   ssh usuario@IP_DO_OUTRO hostname   # tem que funcionar sem pedir senha
   ```
   No Mac, ative *Ajustes → Geral → Compartilhamento → Login Remoto*.
3. Edite `hosts.txt` com os IPs e quantos processos cada máquina recebe (`slots`).
4. Rode a partir da máquina principal:
   ```bash
   mpirun --hostfile hosts.txt -np 8 \
          --mca btl_tcp_if_include 192.168.0.0/24 \
          ./build/life_mpi -n 16384 -g 800
   ```
   A primeira linha impressa mostra o host do rank 0. Para ver onde cada rank
   rodou, acrescente `--display-map`.
5. Benchmark em dois nós (gera outra pasta de resultados):
   ```bash
   HOSTFILE=hosts.txt PROCS="2 4 6 8" OUT=resultados_2nos \
   EXTRA="--mca btl_tcp_if_include 192.168.0.0/24" ./scripts/benchmark.sh
   ```

Problemas comuns:
* `prted: command not found` na máquina remota: o shell não interativo não tem
  o Open MPI no PATH. Use `--prefix /opt/homebrew` (Mac) ou `--prefix /usr`
  (Linux), ou ajuste o PATH no `.bashrc`/`.zshenv` remoto.
* Trava na inicialização: firewall bloqueando portas TCP (desative-o
  temporariamente) ou interface de rede errada (ajuste `btl_tcp_if_include`).
* Distribuição padrão `--map-by slot`: os ranks 0–3 vão para a 1ª máquina e
  os 4–7 para a 2ª. Como as faixas são consecutivas, **só a fronteira entre o
  rank 3 e o rank 4 passa pela rede**. É a melhor distribuição para essa
  decomposição, e vale mencionar na apresentação. Para comparar, rode com
  `--map-by node`: os ranks alternam de máquina e **toda** fronteira cruza a
  rede.

## Roteiro sugerido para a apresentação (5–6 min)

1. **O problema (30 s):** regras do Jogo da Vida. Cada célula só depende dos 8 vizinhos.
2. **Decomposição (1 min 30 s):** faixas de linhas, linhas fantasma, por que
   faixas (contíguas → 1 `Send` por borda). Mostrar o GIF: à esquerda as
   faixas de cada processo; à direita o zoom na fronteira, onde as células passam
   de uma faixa para a outra (é isso que a troca de bordas garante).
3. **Comunicação (1 min 30 s):** scatter manual, troca de bordas com ordem
   par/ímpar (deadlock), gather manual. Mostrar `troca_bordas()`.
4. **Demonstração (1 min):** `make check` (mesmo hash) e, dentro de `no1`,
   `mpirun --hostfile hosts_lima.txt -np 8 ...`, mostrando o mapa com a
   fronteira que atravessa a rede.
5. **Resultados (1 min):** aba Comparação da planilha. Em uma máquina, 4
   processos dão 3,32× (quase ideal, porque o problema é grande); com a segunda
   máquina chega a 3,52× (1,09× mais rápido). A rede tem custo (com o mesmo nº
   de processos, 1 nó é 4–8 % mais rápido), e o mapeamento em blocos evita parte
   dele (+12 % no alternado). Nas VMs o ganho é limitado porque as duas dividem
   o mesmo processador e a mesma memória.
