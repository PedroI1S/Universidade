# Laboratório: Servidor Central de Logs (Rsyslog) em VM

Este laboratório implementa uma infraestrutura completa de coleta, centralização e monitoramento de logs em tempo real, utilizando uma máquina virtual Ubuntu 24.04 ARM64 executada no macOS Apple Silicon via virtualização nativa (`vz` do Lima). O sistema atua como **Log Server Central (Rsyslog)** e recebe registros originados a partir de arquivos em `/var/log/` de múltiplas máquinas (o Mac hospedeiro e um cliente Linux dedicado).

---

## 1. Visão Geral e Arquitetura

O ambiente é composto por:
1. **Servidor Central (VM Ubuntu 24.04 - `atividade-logserver`)**:
   - Daemon **Rsyslog 8.2312** com os módulos `imudp` (portas 514 e 5140) e `imtcp` (portas 514 e 50514).
   - Módulo **`imfile`** ativo para ingestão de arquivos texto de `/var/log/`.
   - Templates dinâmicos para particionar os logs por máquina (`%HOSTNAME%`) e por serviço (`%PROGRAMNAME%`).
   - Arquivo consolidado (`/var/log/remotelogs/central.log`) para auditoria em tempo real (`tail -f`).
2. **Máquina 1 (Hospedeiro macOS - MacBook do Aluno)**:
   - Script forwarder em Python (`forward_mac_logs.py`) que lê registros reais do arquivo `/var/log/install.log` e eventos locais, formatando-os segundo o protocolo Syslog (RFC 3164) e transmitindo-os via TCP (50514) e UDP (5140).
3. **Máquina 2 (Cliente Linux - `cliente-linux-01`)**:
   - Serviço em segundo plano (`cliente-linux-forwarder.service`) que monitora continuamente os arquivos `/var/log/cliente01/app.log` (tag `app-servico`) e `/var/log/cliente01/auth.log` (tag `auth-audit`), transmitindo via TCP 50514 com buffer em disco.

```mermaid
flowchart TD
    subgraph macOS["Máquina 1 (macOS Host)"]
        MacLog["/var/log/install.log"] --> MacForwarder["forward_mac_logs.py"]
        MacEvent["Eventos de Auditoria"] --> MacForwarder
    end

    subgraph LinuxClient["Máquina 2 (Cliente Linux)"]
        AppLog["/var/log/cliente01/app.log"] --> ClientAgent["linux_forwarder.py (imfile)"]
        AuthLog["/var/log/cliente01/auth.log"] --> ClientAgent
    end

    subgraph LogServer["Servidor Central (VM Ubuntu - Rsyslog)"]
        PortTCP["TCP 50514 / 514 (imtcp)"]
        PortUDP["UDP 5140 / 514 (imudp)"]
        LocalFile["/var/log/servidor-local.log (imfile local)"]

        MacForwarder -->|TCP 50514 / UDP 5140| PortTCP
        MacForwarder -.-> PortUDP
        ClientAgent -->|TCP 50514| PortTCP

        PortTCP --> Router["Roteamento e Filtros"]
        PortUDP --> Router
        LocalFile --> Router

        Router --> DirMac["/var/log/remotelogs/Pedros-MacBook-Air/"]
        Router --> DirLinux["/var/log/remotelogs/cliente-linux-01/"]
        Router --> DirServer["/var/log/remotelogs/servidor-local/"]
        Router --> Central["/var/log/remotelogs/central.log (Consolidado)"]
    end
```

---

## 2. Decisões de Projeto: Rsyslog vs Syslog-ng

O enunciado permitia a escolha entre **rsyslog** e **syslog-ng**. Optou-se pelo **Rsyslog**:
- **Padrão nativo do Ubuntu e Debian**: já vem integrado às distribuições oficiais com suporte pleno a `systemd` e `apparmor`.
- **Módulo `imfile` maduro**: permite ler arquivos convencionais de `/var/log/` como streams de eventos syslog com baixo consumo de memória.
- **Buffer em disco (`ActionQueue`)**: proteção nativa contra indisponibilidade do servidor sem perda de pacotes.
- **Templates flexíveis**: particionamento em diretórios dinâmicos por IP e Hostname sem necessidade de scripts auxiliares.

---

## 3. Estrutura de Arquivos

```
SegurancaComputacional/rsyslog/
├── Demonstrar.command      # Executável de 1 clique no macOS para demonstração ao vivo / vídeo
├── executar-mac.sh         # Script principal de automação no macOS (inicia VM, instala, envia logs, testa)
├── vm.yaml                 # Definição da VM Lima (Ubuntu 24.04 ARM64, vz, port forwarding)
├── server-rsyslog.conf     # Configuração do Rsyslog Server (imudp, imtcp, imfile, templates)
├── client-rsyslog.conf     # Configuração de referência do cliente Linux rsyslog
├── instalar.sh             # Script de provisionamento e firewall executado dentro da VM
├── testar.sh               # Bateria de testes e geração de relatórios de conformidade
├── forward_mac_logs.py     # Agente Python de encaminhamento de logs do macOS
├── linux_forwarder.py      # Agente Python de monitoramento de arquivos do cliente Linux
├── ROTEIRO_APRESENTACAO.md # Roteiro de fala e apresentação para gravação de vídeo ou aula
├── README.md               # Este documento técnico
└── evidencias/             # Evidências geradas pela execução dos testes
    ├── ambiente-vm.txt     # Estado e recursos alocados na VM
    ├── instalacao.txt      # Log completo da instalação
    └── <TIMESTAMP>/        # Relatório detalhado da execução
        ├── execucao.txt            # Saída completa de console
        ├── portas-ativas.txt       # Confirmação dos sockets 514 e 50514
        ├── arvore-remotelogs.txt   # Listagem dos arquivos particionados
        ├── validacao-sintaxe.txt   # Validação formal rsyslogd -N1
        └── central-recentes.log    # Amostra dos eventos recebidos
```

---

## 4. Como Executar

### Opção A: Execução com 1 Clique (Recomendado)
No macOS Finder, dê duplo clique em:
```
Demonstrar.command
```

### Opção B: Via Terminal no macOS
```bash
cd /Users/pedro/Documents/8_Semestre/SegurancaComputacional/rsyslog
bash executar-mac.sh
```

### Comandos Úteis do Lima:
```bash
# Listar VMs ativas
limactl list

# Acessar shell interativo da VM
limactl shell atividade-logserver

# Acompanhar logs em tempo real dentro da VM
limactl shell atividade-logserver -- sudo tail -f /var/log/remotelogs/central.log

# Desligar a VM após o término da aula/gravação
limactl stop atividade-logserver
```

---

## 5. Verificação dos Requisitos da Atividade

| Requisito do Enunciado | Implementação | Evidência Comprovada |
|---|---|---|
| **Instalar numa VM um log server (rsyslog ou syslog-ng)** | Ubuntu 24.04 em VM Lima (`vz` nativo ARM64) com Rsyslog 8.2312.0 ativo nas portas 514 (UDP/TCP) e 50514 (TCP). | `portas-ativas.txt`, `instalacao.txt` |
| **Configurá-lo para obter os registros a partir dos seus arquivos de log (/var/log)** | Módulo `imfile` ativo no servidor (`/var/log/servidor-local.log`), leitura de `/var/log/install.log` no Mac e monitoramento de `/var/log/cliente01/app.log` e `auth.log` no cliente Linux. | `servidor-auditoria.log`, `macos-install.log`, `app-servico.log` |
| **Incluir os logs de mais de uma máquina** | Integrados logs do macOS (`Pedros-MacBook-Air`), do Cliente Linux (`cliente-linux-01`) e da máquina local (`servidor-local`). | `/var/log/remotelogs/` particionado por host em `arvore-remotelogs.txt` |
| **Demonstração para o professor ou vídeo** | Script `Demonstrar.command` automatizado com modo interativo e roteiro detalhado em `ROTEIRO_APRESENTACAO.md`. | Script de apresentação e vídeo guiado |

---

## 6. Referências Técnicas
- [Install and Setup Rsyslog Server on Ubuntu - kifarunix.com](https://kifarunix.com/install-and-setup-rsyslog-server-on-ubuntu/)
- [Installing the latest syslog-ng on Ubuntu - syslog-ng.com](https://www.syslog-ng.com/community/b/blog/posts/installing-the-latest-syslog-ng-on-ubuntu-and-other-deb-distributions)
- [Documentação Oficial do Rsyslog - Módulo imfile](https://www.rsyslog.com/doc/v8-stable/configuration/modules/imfile.html)
- [Lima VM (Linux virtual machines on macOS)](https://lima-vm.io/)
