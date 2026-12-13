# Roteiro de Demonstração e Gravação de Vídeo

> [!IMPORTANT]
> **Aviso sobre entrega:** Conforme as instruções do professor, **não serão aceitos links do Google Drive, Dropbox ou pastas compactadas (.zip/.rar)**. Se optar por gravar vídeo, hospede-o como **Vídeo Não Listado no YouTube**, grave via **Loom**, ou anexe diretamente o arquivo de vídeo (.mp4/.mov) no AVA/Teams/Google Classroom da disciplina.

---

## 1. Visão Geral da Apresentação
- **Tempo estimado:** 2 a 3 minutos.
- **Objetivo:** Comprovar a instalação da VM, a configuração do servidor central de logs (Rsyslog), a ingestão a partir de arquivos em `/var/log/` e a recepção simultânea de logs de múltiplas máquinas.

---

## 2. Roteiro Passo a Passo (O que falar e mostrar)

### Etapa 1: Abertura e Apresentação do Cenário (30 segundos)
- **O que falar:**
  > *"Olá, professor. Esta é a demonstração da atividade de Servidor Central de Logs para a disciplina de Segurança Computacional. Nós criamos uma máquina virtual Ubuntu 24.04 ARM64 rodando nativamente no macOS com o hypervisor vz do Lima. Nela, instalamos e configuramos o Rsyslog para atuar como servidor central de telemetria, escutando nas portas 514 UDP e 50514 TCP. O servidor foi configurado tanto com o módulo imfile para capturar arquivos locais de log, quanto com templates dinâmicos para separar os logs por máquina de origem."*
- **O que mostrar:**
  Abra o terminal e mostre a VM ativa:
  ```bash
  limactl list
  ```

---

### Etapa 2: Mostrando as Configurações do Servidor (45 segundos)
- **O que falar:**
  > *"Aqui na configuração `/etc/rsyslog.d/00-logserver.conf`, podemos ver os módulos carregados: `imudp` nas portas 514 e 5140, e `imtcp` nas portas 514 e 50514 para garantir entrega confiável sobre TCP. Também ativamos o módulo `imfile` com pooling de 1 segundo para ler arquivos de `/var/log/`. Além disso, definimos templates dinâmicos para que cada máquina remota tenha sua própria pasta em `/var/log/remotelogs/` particionada pelo Hostname e pelo nome do programa."*
- **O que mostrar:**
  Execute no terminal:
  ```bash
  limactl shell atividade-logserver -- sudo cat /etc/rsyslog.d/00-logserver.conf
  limactl shell atividade-logserver -- sudo ss -4tulpn | grep -E '514|50514'
  ```

---

### Etapa 3: Execução da Demonstração e Múltiplas Máquinas (60 segundos)
- **O que falar:**
  > *"Agora vamos executar a automação que demonstra o envio a partir de múltiplas máquinas:*
  > *1. O host macOS (MacBook Air), lendo eventos reais do arquivo `/var/log/install.log` do Mac e enviando via TCP e UDP.*
  > *2. Um cliente Linux independente (`cliente-linux-01`), monitorando arquivos em `/var/log/cliente01/app.log` e `/var/log/cliente01/auth.log` via imfile e forwarder TCP.*
  > *3. O próprio servidor local gerando registros em `/var/log/servidor-local.log`."*
- **O que mostrar:**
  Execute o script de demonstração:
  ```bash
  bash /Users/pedro/Documents/8_Semestre/SegurancaComputacional/rsyslog/executar-mac.sh
  ```
  *(Ou dê duplo clique em `Demonstrar.command`)*.

---

### Etapa 4: Validação dos Registros e Particionamento (45 segundos)
- **O que falar:**
  > *"Como podemos verificar na saída do comando, todos os testes foram aprovados. Indo até `/var/log/remotelogs/`, vemos que o servidor criou dinamicamente os diretórios para cada máquina:*
  > *- Na pasta `Pedros-MacBook-Air`, temos os logs reais do instalador do macOS e eventos de segurança.*
  > *- Na pasta `cliente-linux-01`, temos os logs de serviço e de auditoria de autenticação recebidos via TCP.*
  > *- Na pasta `servidor-local`, os eventos obtidos via imfile.*
  > *E no arquivo `central.log`, temos a visão unificada em tempo real de toda a infraestrutura."*
- **O que mostrar:**
  Execute no terminal para exibir a árvore de logs e a cauda do log unificado:
  ```bash
  limactl shell atividade-logserver -- sudo ls -laR /var/log/remotelogs/
  limactl shell atividade-logserver -- sudo tail -n 12 /var/log/remotelogs/central.log
  ```

---

### Etapa 5: Fechamento (15 segundos)
- **O que falar:**
  > *"Todas as configurações, scripts e evidências com hash e timestamps foram salvas na pasta do projeto. O sistema está plenamente funcional e atende a todos os requisitos solicitados. Muito obrigado."*

---

## 3. Checklist Rápido Pré-Gravação / Pré-Apresentação

- [ ] VM está pronta: `limactl list` mostra `atividade-logserver` como `Running` ou `Stopped`.
- [ ] Rodar um teste de validação rápido: `bash executar-mac.sh`.
- [ ] Conexão de rede ativa no Mac.
- [ ] Se gravar a tela, certifique-se de que a fonte do terminal esteja em tamanho legível (mínimo 14pt ou 16pt).
- [ ] Se gravar vídeo, publicar no YouTube como **Não Listado** (qualquer um com o link pode assistir, sem aparecer em buscas públicas) ou via Loom.
