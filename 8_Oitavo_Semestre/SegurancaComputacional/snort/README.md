# Atividade: instalação do Snort e criação de três regras

O laboratório cria uma VM Ubuntu 24.04 ARM64 no Mac, instala o Snort e testa três regras próprias: monitoramento de IP de destino, acesso à porta Telnet e requisição de ping. A VM se chama `atividade-snort` e usa Lima com virtualização nativa do macOS, 2 CPUs, 2 GiB de RAM e disco virtual de 12 GiB.

**Execução verificada em 21/10/2026:** Ubuntu 24.04.5 LTS, kernel `6.8.0-142-generic`, Snort 2.9.20 (Build 82). A configuração foi validada; os testes offline e ao vivo produziram exatamente três alertas cada, um por regra. Na captura ao vivo, os seis pacotes foram analisados, sem perdas nem erros de checksum. A limpeza das interfaces, do namespace e dos processos foi conferida após os testes. A VM foi desligada ao terminar para liberar RAM; o script de demonstração a inicia novamente.

As evidências da execução final estão em [`evidencias/20261021T195631Z-3880/`](evidencias/20261021T195631Z-3880/): [execução completa](evidencias/20261021T195631Z-3880/execucao.txt), [alertas offline](evidencias/20261021T195631Z-3880/alertas-offline.txt) e [captura ao vivo](evidencias/20261021T195631Z-3880/captura-ao-vivo.txt).

Foi escolhido o **Snort 2.9.20**, disponibilizado pelo Ubuntu 24.04, para utilizar a configuração `snort.conf` e as regras no formato dos tutoriais da atividade. É a linha legada do Snort; o Snort 3 utiliza outra configuração e não deve receber este `snort.conf`. [Pacotes oficiais do Ubuntu](https://packages.ubuntu.com/search?keywords=snort&searchon=names&suite=noble&section=all), [site oficial do Snort](https://www.snort.org/).

## Executar no Mac

O Lima foi instalado com `brew install lima`. A partir da raiz deste workspace:

```bash
cd SegurancaComputacional/snort
bash executar-mac.sh
```

Também é possível dar duplo clique em `Demonstrar.command`. Na primeira execução, o download do Ubuntu e a instalação dos pacotes precisam de Internet e podem demorar. Nas próximas execuções, o script reutiliza a VM e repete os testes. Os arquivos de resultado são copiados para `evidencias/`, em subpastas por execução.

Comandos úteis no Mac:

```bash
limactl list
limactl shell atividade-snort
limactl stop atividade-snort
limactl start atividade-snort
```

Dentro da VM, o projeto está em `/opt/snort-atividade` e a configuração instalada está em `/etc/snort/atividade`. O disco da VM é gerenciado pelo Lima em `~/.lima/atividade-snort`; a pasta da atividade contém a receita para recriá-la. A VM é criada sem montar as pastas do Mac. [Instalação do Lima](https://lima-vm.io/docs/installation/), [comandos de uso](https://lima-vm.io/docs/usage/).

## Instalação e configuração

O script `instalar.sh` executa no Ubuntu:

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends snort python3-scapy iproute2
sudo systemctl stop snort.service
sudo systemctl disable snort.service
sudo install -d /etc/snort/atividade
sudo install -m 644 local.rules snort.conf /etc/snort/atividade/
snort -V
sudo snort -T -c /etc/snort/atividade/snort.conf
```

O serviço automático é desativado dentro desta VM dedicada porque o laboratório inicia o Snort explicitamente com a sua própria configuração. `-T` valida a configuração e as regras. O arquivo `snort.conf` define `HOME_NET` como `192.0.2.0/24`, habilita a verificação dos checksums e inclui somente as três regras locais.

Para usar uma VM Ubuntu 24.04 já existente, copie os arquivos da atividade para ela e execute, dentro da pasta:

```bash
sudo bash instalar.sh
sudo bash testar.sh
```

## As três regras

O arquivo entregável é `local.rules`. Cada regra tem um `sid` próprio e `rev:1`, que identifica sua primeira revisão. No cabeçalho, `any any` representa qualquer IP e porta de origem; `->` indica o sentido da análise. Em ICMP, o campo de porta é `any`, pois ICMP não tem portas TCP/UDP.

### 1. Monitorar um IP de destino

```snort
alert ip any any -> 192.0.2.10 any (msg:"LAB - Acesso ao IP monitorado 192.0.2.10"; sid:1000001; rev:1;)
```

Gera alerta para pacotes IPv4 enviados a `192.0.2.10`, independentemente da porta. Pode servir para acompanhar acessos a um servidor específico. O teste positivo usa UDP para esse IP; o controle troca apenas o destino para `192.0.2.11`.

### 2. Detectar tentativa de acesso à porta Telnet

```snort
alert tcp any any -> $HOME_NET 23 (msg:"LAB - Tentativa de acesso a porta Telnet 23"; flags:S; sid:1000002; rev:1;)
```

Gera alerta para um pacote TCP com a flag SYN, sem outras flags, destinado à porta 23 da rede monitorada. Identifica uma tentativa de início de conexão; não comprova login ou sessão Telnet estabelecida. O controle usa a porta 22 no mesmo destino `192.0.2.20`.

### 3. Detectar requisição de ping

```snort
alert icmp any any -> $HOME_NET any (msg:"LAB - Ping ICMP Echo Request detectado"; itype:8; icode:0; sid:1000003; rev:1;)
```

Gera alerta para ICMP Echo Request, tipo 8 e código 0. Uma resposta Echo Reply, tipo 0, não deve disparar a regra. O destino positivo é `192.0.2.20`, evitando sobreposição com a regra do IP monitorado. Detectar ping não significa, por si só, detectar um ataque.

As três regras usam **`alert`**: detectam e registram, sem bloquear o tráfego. O enunciado apresenta bloqueio de porta como exemplo; nesta atividade, a regra de porta monitora tentativas. Bloqueio efetivo exigiria configurar o Snort como IPS inline e usar a ação apropriada; apenas trocar o texto da mensagem não bloqueia pacotes. [Visão geral oficial de IDS/IPS](https://www.snort.org/).

## Testes e evidências

`trafego.py` usa Scapy para criar seis frames Ethernet com endereços e checksums válidos. O arquivo PCAP permite repetir exatamente os mesmos casos. Os horários fixos do PCAP são dados sintéticos de teste e não representam o horário de execução; o horário real está em `execucao.txt`.

| Caso | Pacote | Resultado esperado |
|---|---|---|
| 1 | UDP → `192.0.2.10:9999` | Um alerta `1000001` |
| 2 | UDP → `192.0.2.11:9999` | Nenhum alerta |
| 3 | TCP SYN → `192.0.2.20:23` | Um alerta `1000002` |
| 4 | TCP SYN → `192.0.2.20:22` | Nenhum alerta |
| 5 | ICMP Echo Request → `192.0.2.20` | Um alerta `1000003` |
| 6 | ICMP Echo Reply → `192.0.2.30` | Nenhum alerta |

O script `testar.sh` executa duas verificações:

1. **Offline:** o Snort lê os seis pacotes do PCAP com `-r` e imprime os alertas com `-A console`.
2. **Ao vivo:** cria o namespace Linux `sc-snort` e um par de interfaces `veth`. O Scapy transmite os seis frames por `sc-snort1`; o Snort captura em `sc-snort0` com `-i`. As interfaces não recebem IP nem gateway, e IPv6 é desativado nelas para evitar tráfego automático. Os pacotes de teste permanecem nesse par isolado.

Em cada teste, o script exige **exatamente um alerta de cada SID**, totalizando três. A captura ao vivo termina depois de seis pacotes ou falha ao atingir o limite de tempo. As interfaces e o namespace criados pelo teste são removidos ao terminar, inclusive em caso de erro.

Cada execução salva:

- `execucao.txt`: ambiente, versões, regras, saídas e resultado das verificações;
- `validacao.txt`: resultado do `snort -T`;
- `casos.pcap`: os seis pacotes de teste;
- `alertas-offline.txt`: alertas da leitura do PCAP;
- `captura-ao-vivo.txt`: inicialização, alertas e estatísticas da captura real.

`evidencias/instalacao.txt` registra a instalação mais recente. Os testes comprovam que estas três regras reconhecem os casos controlados. A configuração mínima foi feita para a atividade e não constitui uma política completa de detecção para uma rede de produção.

O aviso `No preprocessors configured` nos logs decorre dessa configuração mínima: as três regras inspecionam cabeçalhos de pacotes individuais. Não foi configurada remontagem de fluxos ou inspeção de protocolos de aplicação. O aviso do Scapy sobre `lo` sem endereço pertence ao namespace isolado, no qual a transmissão utiliza explicitamente a interface Ethernet `sc-snort1`.

## Roteiro curto para apresentar

1. Mostrar `limactl list` e, dentro da VM, `cat /etc/os-release` e `snort -V`.
2. Abrir `local.rules` e explicar o IP de destino, a porta 23 com SYN e o ICMP tipo 8.
3. Executar `bash executar-mac.sh` no Mac ou `sudo bash testar.sh` na pasta do projeto dentro da VM.
4. Mostrar os três alertas de cada modalidade e a mensagem de sucesso dos controles.
5. Explicar que `alert` registra a ocorrência e que bloqueio exige implantação inline.

## Referências

- [Snort — site oficial e visão geral](https://www.snort.org/).
- [Snort no Ubuntu 24.04 — consulta oficial de pacotes](https://packages.ubuntu.com/search?keywords=snort&searchon=names&suite=noble&section=all).
- [Lima — instalação](https://lima-vm.io/docs/installation/) e [uso de VMs Linux](https://lima-vm.io/docs/usage/).
- [Tutorial UpCloud indicado no enunciado](https://upcloud.com/community/tutorials/installing-snort-on-debian/).
- [Vídeo indicado no enunciado 1](https://www.youtube.com/watch?v=HWuUW4XGxHo).
- [Vídeo indicado no enunciado 2](https://youtu.be/TQK6mlggIFU).

Os três últimos links foram fornecidos no enunciado como material complementar; o procedimento executado está integralmente nos scripts desta pasta.
