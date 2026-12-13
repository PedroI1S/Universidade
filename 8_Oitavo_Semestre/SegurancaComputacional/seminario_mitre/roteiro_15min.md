# Roteiro — MITRE ATT&CK: Design and Philosophy (15 min)

Artigo: Strom, Applebaum, Miller, Nickels, Pennington, Thomas — *MITRE ATT&CK®: Design and Philosophy*, MITRE, 2018 (rev. mar/2020).

**Meta de tempo:** 15:00 (tolerância ±1 min; passou de 17:00 a apresentação é cortada).
**Ritmo-alvo:** ~130 palavras/min. ~11 slides → média de ~1min20 por slide.

| # | Bloco | Início | Duração | Slides |
|---|-------|--------|---------|--------|
| 1 | Abertura e motivação | 0:00 | 1:30 | 1–2 |
| 2 | Origem e histórico | 1:30 | 1:30 | 3 |
| 3 | O modelo: TTPs e a matriz | 3:00 | 3:00 | 4–5 |
| 4 | Objetos e relacionamentos | 6:00 | 2:00 | 6 |
| 5 | Filosofia: os 3 pilares | 8:00 | 2:30 | 7–8 |
| 6 | Metodologia na prática | 10:30 | 2:00 | 9 |
| 7 | Casos de uso e "cobertura" | 12:30 | 1:30 | 10 |
| 8 | Conclusão e análise crítica | 14:00 | 1:00 | 11 |

---

## Bloco 1 — Abertura e motivação (0:00 → 1:30)

**Slide 1 — Título** (artigo, autores, MITRE, 2018/2020, Pedro Mariano dos Santos, Prof. Adriano Serckumecka)
Visual: à direita, animação de ~5 s. Parte da evidência `powershell.exe lê a memória do lsass.exe`, varre as táticas até travar em **Credential Access**, desce pelas técnicas até **OS Credential Dumping** e mostra o resultado: TA0006 → T1003 → T1003.001.

> "Eu sou o Pedro e vou apresentar o artigo *MITRE ATT&CK: Design and Philosophy*.
> *(sigla)* ATT&CK é a sigla de Adversarial Tactics, Techniques and Common Knowledge: táticas, técnicas e conhecimento comum dos adversários. E a MITRE é uma organização americana sem fins lucrativos que mantém esse projeto.
> *(enquanto a animação roda)* A ideia é chegar nisso: dada uma evidência, saber **o objetivo** do atacante, a tática, e **como ele faz**, a técnica. Mas antes, o problema."

**Slide 2 — O problema**
Visual: no topo, o alerta sendo digitado e as perguntas. Embaixo, três cards: "Alto nível demais" (Cyber Kill Chain, STRIDE), **"O que faltava: uma linguagem comum"** (no meio, em destaque) e "Baixo nível demais" (bases de exploits e malware). Espere os cards entrarem (~3 s) antes de falar deles.

> "Imagine que você é analista de um SOC e chega este alerta. É grave? O que o invasor fez antes e o que vai fazer depois?
> *(sigla)* SOC é o Security Operations Center, o centro de operações de segurança que monitora os alertas da empresa.
> Até 2013, não existia uma linguagem comum para descrever *o que o atacante faz depois que entra na rede*. Modelos como a Cyber Kill Chain e o STRIDE são de alto nível demais: dizem 'o atacante vai se instalar', mas não *como*.
> *(sigla)* A Cyber Kill Chain divide o ataque em sete fases. E STRIDE é a sigla de seis tipos de ameaça: falsificação de identidade, adulteração, repúdio, vazamento de informação, negação de serviço e elevação de privilégio.
> Bases de exploits e de malware são de baixo nível demais: descrevem uma falha ou um arquivo específico, sem dizer quem usa e para quê. Faltava o meio: **uma linguagem comum**, entendida tanto por quem ataca quanto por quem defende.
> O artigo explica como a MITRE criou o ATT&CK para preencher esse vazio e, principalmente, **a filosofia** por trás do design."

✅ **Checkpoint: 1:30**

---

## Bloco 2 — Origem e histórico (1:30 → 3:00)

**Slide 3 — Linha do tempo**
2010 FMX → 2013 1º modelo (Windows) → 2015 público: 96 técnicas / 9 táticas → 2017 Linux/macOS, PRE-ATT&CK, Mobile → 2019 Cloud + tática Impact → 2020 ICS + subtécnicas.

> "O ATT&CK nasceu dentro do **FMX**, um laboratório vivo da MITRE: uma parte da própria rede corporativa usada para testar detecção. A mentalidade era **'assume breach'** — parta do princípio de que o invasor já está dentro.
> Um time vermelho emulava grupos reais (APTs), e um time azul tentava detectá-los.
> *(sigla)* APT é Advanced Persistent Threat: grupos sofisticados que ficam muito tempo escondidos na rede da vítima.
> A métrica era uma só: **'Quão bem estamos detectando comportamento de adversário documentado?'**
> Para medir isso, os dois times precisavam de um vocabulário comum. Esse vocabulário virou o ATT&CK.
> *(apontando a linha do tempo)* Em 2013 ele cobria só Windows; em 2015 virou público, com 96 técnicas em 9 táticas; depois vieram Linux, macOS, Mobile, nuvem, a tática Impact e sistemas industriais; e em 2020, as subtécnicas. Tudo isso com contribuições da comunidade."

✅ **Checkpoint: 3:00**

---

## Bloco 3 — O modelo: TTPs e a matriz (3:00 → 6:00) ⭐ bloco central

**Slide 4 — Tática, técnica, subtécnica, procedimento**
Visual: quatro faixas, do porquê ao como, com o mesmo exemplo da capa:
- **Tática** (por quê): Credential Access
- **Técnica** (como): OS Credential Dumping — T1003
- **Subtécnica** (como, mais específico): LSASS Memory — T1003.001
- **Procedimento** (o que um grupo fez de fato): APT28 usa PowerShell para injetar no lsass.exe e extrair credenciais

> "O modelo tem quatro níveis.
> *(sigla)* Na área, esse conjunto é chamado de TTP: táticas, técnicas e procedimentos.
> A **tática** é o *porquê*: o objetivo de curto prazo do atacante — persistir, descobrir informações, mover-se lateralmente, exfiltrar dados.
> A **técnica** é o *como*: o meio de atingir aquele objetivo. Despejar credenciais do sistema operacional é uma forma de obter credenciais.
> A **subtécnica**, adicionada em 2020, detalha ainda mais: despejar da memória do LSASS, do SAM do Windows ou do /etc/shadow no Linux.
> *(sigla)* O LSASS é o processo do Windows que guarda as credenciais de quem está logado. E o SAM é a base de senhas das contas locais.
> E o **procedimento** é a implementação real observada: o grupo APT28 usando PowerShell para fazer isso. Note que um procedimento pode envolver várias técnicas — aqui temos PowerShell, injeção de processo e dump do LSASS."

**Slide 5 — A matriz Enterprise**
Visual: recorte animado da matriz de março de 2020 (12 táticas, 3 técnicas cada). **OS Credential Dumping acende em laranja** (o exemplo da apresentação). Valid Accounts, Scheduled Task/Job, Process Injection e Input Capture ficam **contornadas de azul** porque aparecem em mais de uma coluna. Rodapé: domínios Enterprise, Mobile e ICS.

> "Visualmente, isso vira a **matriz**: cada coluna é uma tática, cada célula é uma técnica. Em laranja está a técnica do nosso exemplo. As azuis aparecem em mais de uma coluna: injeção de processo, por exemplo, serve tanto para evasão de defesa quanto para escalação de privilégio. Por isso as táticas funcionam como *tags*. E isto é só um recorte: a matriz real tem centenas de técnicas.
> O ATT&CK é dividido em **domínios**: Enterprise — que inclui Windows, Linux, macOS e nuvem —, Mobile e ICS, de sistemas industriais.
> *(sigla)* ICS vem de Industrial Control Systems, como os de usinas e fábricas.
> Por que as subtécnicas? Com o crescimento, algumas técnicas eram amplíssimas e outras específicas demais. As subtécnicas nivelaram a abstração e reduziram o número de técnicas a um tamanho gerenciável."

✅ **Checkpoint: 6:00**

---

## Bloco 4 — Objetos e relacionamentos (6:00 → 8:00)

**Slide 6 — Modelo de objetos** (Fig. 3 + exemplo da Fig. 4)
Visual: diagrama com a técnica no centro e as setas sendo desenhadas: Grupo APT28 (`G0007`) *usa* → LSASS Memory (`T1003.001`) *atinge* → Credential Access (`TA0006`); Mimikatz (`S0002`) *implementa*; Credential Access Protection (`M1043`) *previne*. Ao lado: o exemplo do artigo, Tool × Malware e os formatos de ID (TA, T, T.###, G, S, M).

> "Além das técnicas, o ATT&CK tem mais três tipos de objeto: **Grupos** — APTs conhecidos, como o APT28; **Software** — dividido em *malware* e *tool*, porque atacantes usam muito ferramentas legítimas, como o PsExec ou o próprio `net` do Windows; e **Mitigações** — classes de controle, sempre neutras quanto a fornecedor, como segmentação de rede, backup ou, no nosso exemplo, a proteção de acesso a credenciais, M1043.
> Eles se relacionam assim: o grupo *usa* software e técnicas; o software *implementa* técnicas; a técnica *atinge* uma tática; e a mitigação *previne* a técnica.
> No exemplo do artigo: o APT28 usa o Mimikatz, que implementa o dump de credenciais da memória do LSASS, para atingir a tática Credential Access.
> Cada técnica também tem campos de **fontes de dados** e **detecção**, o que permite perguntar: 'se eu monitoro processos, quais técnicas consigo ver?'. Tudo é versionado e publicado em STIX no GitHub."
> *(sigla)* STIX é um formato padrão, em JSON, para trocar informações sobre ameaças entre ferramentas.

✅ **Checkpoint: 8:00**

---

## Bloco 5 — Filosofia: os 3 pilares (8:00 → 10:30) ⭐ coração do artigo

**Slide 7 — Três pilares**
1. Perspectiva do adversário
2. Uso empírico
3. Abstração de nível médio

> "Este é o ponto principal do artigo: **por que** o ATT&CK foi desenhado assim. São três ideias.
> **Um — perspectiva do adversário.** Modelos como a tríade CIA, o CVSS ou o DREAD olham do ponto de vista do defensor ou do risco.
> *(sigla)* Lembrando: CIA é confidencialidade, integridade e disponibilidade. O CVSS dá uma nota de zero a dez para a gravidade de uma vulnerabilidade, e o DREAD pontua o risco de uma ameaça.
> O ATT&CK descreve o mundo como o atacante vê. Isso muda a pergunta de 'o que aconteceu?' para 'o que pode acontecer?' e dá contexto ao alerta solto do início.
> **Dois — uso empírico.** Ele não lista ataques teóricos; vem de relatos reais: relatórios de inteligência, conferências, amostras de malware, contribuições da comunidade. Incidentes não reportados publicamente também contam como evidência, desde que a fonte seja crível. Informação vazada ou classificada é recusada.
> O terceiro pilar é o argumento central do artigo, então ele ganha um slide próprio."

**Slide 8 — Níveis de abstração** (Fig. 5: Kill Chain/STRIDE → ATT&CK → bases de exploits)

> "**Três — abstração de nível médio.** No topo estão a Cyber Kill Chain e o STRIDE: ótimos para entender o processo, ruins para dizer qual ação específica detectar. Embaixo estão as bases de exploits e de malware: detalhadas, mas sem contexto. O ATT&CK fica no meio: concreto o suficiente para mapear para uma defesa, e geral o suficiente para não depender de uma ferramenta específica.
> Um exemplo de evolução: em 2019 entrou a tática **Impact**, para ransomware, wipers e DDoS.
> *(sigla)* DDoS é a negação de serviço distribuída: muitas máquinas sobrecarregando um alvo ao mesmo tempo. E wiper é o malware feito para apagar dados.
> Antes o modelo cobria quase só confidencialidade; com Impact, cobre a tríade CIA inteira. E aqui vale o detalhe: o que define a tática é a **intenção** — apagar arquivos para esconder rastros é Defense Evasion; apagar para destruir é Impact."

✅ **Checkpoint: 10:30**

---

## Bloco 6 — Metodologia na prática (10:30 → 12:30)

**Slide 9 — Process Injection vs. SQL Injection** (tabela de duas colunas)

| | Process Injection | SQL Injection |
|---|---|---|
| Natureza | Funcionalidade legítima abusada | Explora falha de código |
| Variações | Muitas, com detecção diferente | Muitas, mas detecção/mitigação iguais |
| Uso | Amplo, muitos grupos | Principalmente acesso inicial |
| Decisão | **Técnica própria + subtécnicas** | **Só um detalhe de** *Exploit Public-Facing Application* |

> "Como a MITRE decide se algo vira técnica? Ela avalia seis critérios: objetivo, ações, quem usa, requisitos, detecção e mitigação. A pergunta-chave é: **isso muda o que o defensor precisa fazer?**
> O artigo dá dois exemplos. **Process Injection**: o atacante injeta código num processo legítimo para se esconder. É uma funcionalidade legítima do sistema, usada por muitos grupos, com variações (DLL, carga reflexiva, *hollowing*) que exigem detecções diferentes.
> *(sigla)* DLL é a biblioteca compartilhada do Windows. No hollowing, o atacante esvazia um processo legítimo e põe o próprio código no lugar.
> Resultado: técnica própria, a T1055, com subtécnicas, em duas táticas.
> **SQL Injection** é famosa, mas não virou técnica. Por quê? As variações não mudam como se detecta nem como se mitiga — é sempre log da aplicação e programação segura. Então ela entrou apenas como detalhe de 'explorar aplicação exposta', a T1190, e os detalhes ficam com o CAPEC, o CWE e o OWASP.
> *(sigla)* O CWE cataloga fraquezas de software, o CAPEC cataloga padrões de ataque contra essas fraquezas, e o OWASP mantém guias de segurança para aplicações web, como o Top 10.
> Isso mostra que o ATT&CK não é um catálogo de ataques famosos: é organizado em função da **defesa**."

✅ **Checkpoint: 12:30**

---

## Bloco 7 — Casos de uso e "cobertura" (12:30 → 14:00)

**Slide 10 — Para que serve, e para que não serve**
Visual: seis cards de uso (Emulação de adversário · Red team · Analíticas comportamentais · Lacunas defensivas · Maturidade de SOC · Inteligência de ameaças), dois alertas em laranja ("Não prova autoria", "Não é checklist") e, embaixo, o ciclo Inteligência → Defesa → Teste → Melhoria.

> "Na prática, o ATT&CK é usado para emular adversários, planejar red teams, criar detecções comportamentais, encontrar lacunas na defesa, avaliar SOCs e estruturar inteligência de ameaças — por exemplo: 'qual é minha postura contra o APT3?'.
> *(sigla)* Red team é a equipe que faz o papel do atacante. E o APT3 é um grupo de espionagem catalogado no ATT&CK.
> Mas o artigo faz dois alertas importantes. **Primeiro:** não atribua um ataque a um grupo só pelas técnicas, porque muitos grupos usam as mesmas. **Segundo:** cobrir 100% do ATT&CK não é realista nem é o objetivo. Rodar `ipconfig` é uma técnica de descoberta, mas gerar alerta toda vez seria absurdo; e o mesmo dado sai do PowerShell. O ATT&CK não é um checklist: é um **ciclo** — inteligência, defesa, teste, melhoria."

✅ **Checkpoint: 14:00**

---

## Bloco 8 — Conclusão e análise crítica (14:00 → 15:00)

**Slide 11 — Conclusão**

> "Resumindo: o ATT&CK é um **vocabulário comum, baseado em ataques reais, que liga o que o atacante faz ao que o defensor pode detectar e mitigar**. Ele virou padrão de mercado justamente pelos três pilares: visão do adversário, base empírica e abstração de nível médio.
> Como crítica: por ser empírico, ele herda o **viés do que é reportado** — muito Windows e muito APT. E a métrica de 'cobertura' é frequentemente mal usada como checklist por fornecedores. Por fim, o documento é de 2020; desde então o modelo evoluiu — por exemplo, o PRE-ATT&CK foi incorporado ao Enterprise como as táticas Reconnaissance e Resource Development.
> *(sigla)* O PRE-ATT&CK cobria o que o atacante faz antes da invasão, como reconhecer o alvo e preparar a infraestrutura.
> Obrigado — fico à disposição para perguntas."

✅ **Fim: 15:00**

---

## Plano de corte e de enchimento (controle de tempo)

**Se estiver atrasado** (ex.: passou de 8:30 no fim do Bloco 4):
- Pule as falas marcadas *(sigla)*: são 14 explicações curtas, ~2 min no total, e nenhuma é necessária para o argumento. Comece pelas de STIX, DLL e ICS, e mantenha ATT&CK e TTP.
- Corte o exemplo da tática Impact (Bloco 5) → economiza ~30 s.
- No Bloco 7, cite só 3 casos de uso → economiza ~20 s.
- No Bloco 4, pule a frase sobre STIX/versionamento → economiza ~10 s.

**Se estiver adiantado** (ex.: antes de 7:30 no fim do Bloco 4):
- Expanda o exemplo do alerta do início: mostre a página real da T1003.001 com os grupos que a usam.
- Explique a regra de herança: mitigações e fontes de dados sobem da subtécnica para a técnica; exemplos de procedimento não.
- Detalhe os critérios de confiabilidade das fontes (consistência, histórico, corroboração, ausência de "saltos analíticos").

---

## Pitch de 1 minuto (separado da apresentação)

> "Quando um invasor entra numa rede, o que ele faz depois? Até pouco tempo, cada empresa descrevia isso de um jeito, e atacantes simulados e defensores não falavam a mesma língua.
> O artigo *MITRE ATT&CK: Design and Philosophy* explica como a MITRE criou uma base de conhecimento pública, construída a partir de **ataques reais**, que organiza o comportamento dos invasores em **táticas** — o objetivo — e **técnicas** — o meio.
> O grande insight é o nível de abstração: concreto o suficiente para virar uma regra de detecção, geral o suficiente para não depender de uma ferramenta. Hoje o ATT&CK é a língua comum de SOCs, red teams e fornecedores de segurança no mundo todo.
> Na apresentação, vou mostrar como o modelo funciona, por que ele foi desenhado assim e como a MITRE decide o que entra — e o que fica de fora."

(~140 palavras ≈ 1 min)

---

## Perguntas prováveis e respostas curtas

**1. Qual a diferença entre tática e técnica?**
Tática é o *porquê* (objetivo, ex.: Credential Access); técnica é o *como* (ex.: OS Credential Dumping). Uma técnica pode servir a várias táticas.

**2. Qual a diferença entre ATT&CK e Cyber Kill Chain?**
A Kill Chain é de alto nível (7 fases lineares) e serve para entender o processo. O ATT&CK é de nível médio: centenas de técnicas, sem ordem obrigatória, mapeáveis a detecção e mitigação. Os dois são complementares.

**3. Por que SQL Injection não é uma técnica?**
Porque as variações não mudam a forma de detectar ou de mitigar; ela é tratada como detalhe de *Exploit Public-Facing Application* (T1190). Os detalhes da vulnerabilidade ficam com CAPEC/CWE.

**4. Qual a diferença entre ATT&CK, CAPEC e CWE?**
CWE = fraquezas no software (ex.: falta de validação de entrada). CAPEC = padrões de ataque contra essas fraquezas. ATT&CK = comportamento do adversário dentro da rede/sistema, observado em incidentes reais.

**5. Dá para atribuir um ataque a um grupo pelas técnicas?**
Não só por elas. Muitos grupos usam as mesmas técnicas; a atribuição exige análise completa (o artigo cita o Diamond Model).

**6. Uma empresa precisa cobrir 100% do ATT&CK?**
Não. O artigo diz explicitamente que isso é irrealista. O certo é priorizar com base nas ameaças relevantes para a organização e testar continuamente.

**7. De onde vêm os dados?**
Relatórios públicos de inteligência, conferências, blogs, repositórios de código, amostras de malware e contribuições da comunidade. Fontes precisam ser confiáveis e rastreáveis; dados vazados ou classificados não são aceitos.

**8. Qual a diferença entre tool e malware?**
Tool = software legítimo ou público que também pode ser usado por defensores (PsExec, Mimikatz, `net`). Malware = software feito para fins maliciosos (PlugX, CHOPSTICK). A separação mostra que atacantes abusam muito de ferramentas legítimas ("living off the land").

**9. Qual a principal limitação?**
Viés de reporte: só entra o que é observado e publicado, então há mais dados sobre Windows e APTs do que sobre Linux/macOS ou crimes menos sofisticados.

---

## Dicas de apresentação
- Ensaie com cronômetro **pelo menos duas vezes**, falando em voz alta, e anote os tempos dos checkpoints.
- Os blocos 3 e 5 valem mais para "domínio do tema": não corte nenhum dos dois.
- Use o mesmo exemplo do início ao fim (alerta do lsass → APT28 → Mimikatz → T1003.001); isso dá coesão.
- Slides com pouco texto: a fala acima é para você, não para colar no slide.
- Use o mesmo vocabulário dos slides: "o porquê" (tática), "o como" (técnica), "o detalhe" (subtécnica).
- Antes de apresentar, confira em attack.mitre.org os números atuais (táticas, técnicas, versão), caso alguém pergunte sobre o estado de hoje.

---

## Usando o arquivo de slides (`apresentacao_mitre_attack.html`)
- Abra no navegador e aperte **F** para tela cheia. Avance com →, Espaço ou clique; volte com ← ou Shift+clique.
- **T** mostra o cronômetro, que começa no primeiro avanço: verde até 16 min, âmbar até 17, vermelho depois. **R** zera.
- Animações a esperar antes de falar do conteúdo: capa (~5 s), alerta digitado no slide 2 (~3 s), cascata da matriz no slide 5 (~4 s), setas do slide 6 (~2 s).
- Sem internet as fontes trocam pelas do sistema, sem quebrar o layout. Para ter um PDF de reserva: Cmd+P → Salvar como PDF.

---

## Áudio de ensaio (`roteiro_audio_14min.mp3`)
- 14:00 no total. É a narração do roteiro a 80% da velocidade, com as falas *(sigla)* numa segunda voz (Microsoft, Thalita).
- Cada troca de slide tem ~2 s de silêncio, um sino e mais ~2 s de silêncio. É a hora de avançar o slide.
- Sinos (slide que começa): 2 → 0:36 · 3 → 2:01 · 4 → 3:18 · 5 → 4:35 · 6 → 5:46 · 7 → 7:15 · 8 → 8:40 · 9 → 9:56 · 10 → 11:44 · 11 → 12:54.
