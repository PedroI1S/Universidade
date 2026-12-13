# Revisão P1 – Controle Automático de Processos

Baseado no seu `resumoControle.pdf` (CA02–CA06) e na Prova A de 15/05/2026.

---

## 1. Revisão rápida

### CA02 – Estrutura do controle (slides 2, 5, 8, 10, 12)
Ciclo: **Referência (SP) → [+/−] Erro → Controlador → Atuador → Planta → Saída (PV) → Sensor → volta ao somador**

| Elemento | Função |
|---|---|
| Controlador | Com base na medição e na referência, **define o comando** para ajustar a saída |
| Atuador | Converte o sinal de controle em **ação física** (variável manipulada) |
| Planta | Processo físico que queremos controlar |
| Sensor | Mede a variável da planta e converte em sinal para o controlador (deve ser **bem mais rápido** que a planta, não "igual") |

Variáveis (diagrama da prova, A→F):
- A = Referência (SP)
- B = Erro
- C = **Ação de controle** (saída do controlador)
- D = **Variável manipulada** (saída do atuador)
- E = **Variável controlada** / saída (PV, saída da planta)
- F = **Variável medida** (saída do sensor)

### CA03 – Diagramas de blocos (slides 8, 9, 10)
- Série: `G1·G2`
- Paralelo (somador): `G1 + G2`
- Malha com realimentação negativa: `G / (1 + G·H)` (H = tudo que está no ramo de retorno)
- **Dica:** ache o ponto de onde sai o ramo de realimentação. Tudo que está entre a entrada do somador e esse ponto entra no `G·F·M` do denominador. Resolva a malha interna primeiro, depois série/paralelo.

### CA04 – Ações básicas (slides 16, 17, 18)
- **P:** `u = Kp·e`. Dá ganho/rapidez. Sozinho deixa erro em regime permanente.
- **I:** `u = Ki·∫e dt`. **Zera o erro estacionário**, mas pode oscilar/aumentar sobressinal.
- **D:** `u = Kd·de/dt`. Reage à taxa de variação e **amortece/estabiliza**. Sensível a ruído.
- **ON/OFF:** só dois níveis, chaveia conforme o sinal do erro.

Diagnóstico pela resposta temporal:

| Sintoma | Correção |
|---|---|
| Lenta, estabiliza **abaixo** da referência (erro estacionário) | Aumentar Kp **e/ou** adicionar Ki |
| Oscilatória / muito sobressinal | **Diminuir Kp**, adicionar/aumentar Kd (e reduzir Ki) |
| Sem oscilação mas muito lenta | Aumentar Kp |
| Oscila sem parar / instável | Reduzir Kp (e Ki), adicionar Kd |

### CA05 – Ziegler-Nichols (slides 12, 13, 17)
**ZN1 – Curva de reação (malha aberta, resposta em S):** trace a tangente no ponto de inflexão e leia **L** (atraso) e **T** (constante de tempo). `K = Δsaída / Δentrada`. Modelo: `G(s) = K·e^(−Ls)/(Ts+1)`.

| Controlador | Kp | Ti | Td |
|---|---|---|---|
| P | T/L | ∞ | 0 |
| PI | 0,9·T/L | 3,3·L | 0 |
| PID | 1,2·T/L | 2·L | 0,5·L |

**ZN2 – Ganho crítico (malha fechada, só P até oscilar sustentado):** ache **Ku** e **Pu**.

| Controlador | Kp | Ti | Td |
|---|---|---|---|
| P | 0,5·Ku | ∞ | 0 |
| PI | 0,45·Ku | Pu/1,2 | 0 |
| PID | 0,6·Ku | Pu/2 | Pu/8 |

Forma de montar: `C(s) = Kp·(1 + 1/(Ti·s) + Td·s)`, ou com Ki = Kp/Ti e Kd = Kp·Td.
Qual usar: resposta em "S" (como S1 do slide 12) → **ZN1**. Resposta oscilatória (como S2) ou planta dada por função de transferência → **ZN2**.

### CA06 – Compensadores (slide 4)
Um compensador é **um zero e um polo**: `G(s) = K(s+z)/(s+p)`.

| Tipo | Condição | Efeito |
|---|---|---|
| Avanço (lead) | **\|z\| < \|p\|** (zero mais perto da origem) | Aumenta velocidade de resposta, melhora margem de fase. Parecido com **PD** |
| Atraso (lag) | **\|p\| < \|z\|** (polo mais perto da origem) | **Reduz erro em regime permanente**, aumenta ganho em baixa frequência. Parecido com **PI** |
| Avanço-atraso | Cascata dos dois | Melhora transitório e regime, projeto mais complexo |

---

## 2. Correção da Prova A (onde você perdeu pontos)

**Q1.** I é falsa (o sensor deve ser mais rápido que a planta, não igual). II e III são verdadeiras. Resposta: **"II e III estão corretas"**.

**Q2b.** Você trocou *Variável Medida* e *Variável Controlada*. Certo: Medida = **F** (saída do sensor), Controlada = **E** (saída da planta).

**Q3.**
- (A) Estabiliza abaixo da referência: aumentar Kp **e** adicionar Ki. Você acertou.
- (B) Oscilatória: **diminuir Kp** (não aumentar) e adicionar Kd. Você errou o item 1.

**Q4.** Só a III é correta. I é falsa (compensador não é "ganho"). II é falsa (no avanço é o **zero** que está mais perto da origem). IV é falsa (avanço ≈ PD, não PI).

**Q5.** Seu método estava certo: K = 20/12 ≈ 1,66, L = 5 ms, T = 20 ms, Kp = T/L = 4. PI: 3,6 e Ti = 16,5 ms. PID: 4,8, Ti = 10 ms, Td = 2,5 ms. Confira com o professor se Kp deve ser dividido pelo ganho K da planta (fórmula completa `1,2·T/(K·L)`). Pelo enunciado, a tabela dá `T/L` direto.

**Q6 (a que mais custou).** Estrutura: `Y/X = G·(F+H) / (1 + G·F·M)`. Esse passo você acertou. O erro foi na substituição:

`G·F·M = (K/s)·(s/(s+3))·(1/(s+6)) = K / ((s+3)(s+6))`. O `s` do F **cancela** com o `1/s` do G.

`F+H = (s+1)/(s+3)`

`Y/X = K(s+1)(s+6) / ( s·[(s+3)(s+6) + K] ) = K(s+1)(s+6) / ( s·(s² + 9s + 18 + K) )`

Você ficou com `S(S+3)(S+6) + K·S`, que seria o caso sem o cancelamento. Sempre cancele fatores comuns antes de montar o denominador.

---

## 3. Exercícios

**E1 (Conceitos).** Responda V ou F e corrija as falsas.
a) O atuador mede a saída da planta.
b) A ação integral elimina o erro em regime permanente.
c) A ação derivativa aumenta a sensibilidade a ruído.
d) Um compensador em atraso tem o zero mais perto da origem que o polo.
e) Variável manipulada é a saída do controlador.

**E2 (Diagrama de blocos, mesma topologia da prova).** Ramo direto G, depois o sinal se divide em H (paralelo) e F. O somador final soma F+H. A realimentação M sai da saída de F e vai ao somador de entrada (negativa). Dados `G = 10/s`, `F = s/(s+2)`, `H = 1/(s+2)`, `M = 1/(s+5)`. Determine `Y/X`.

**E3 (Blocos, simples).** Dois blocos em série `G1 = 1/(s+1)` e `G2 = 2/(s+3)` com realimentação unitária negativa. Determine `Y/X`.

**E4 (Diagnóstico).** Para cada resposta, diga duas alterações em Kp, Ki, Kd:
a) A saída sobe devagar, sem oscilar, e para em 70% da referência.
b) A saída ultrapassa muito a referência e oscila por muito tempo antes de acomodar.
c) A saída alcança rápido a referência, mas com sobressinal grande de uma única oscilação, sem erro final.

**E5 (Ações básicas, estilo slide 16).** Ganhos 0,5. O erro é uma rampa `e(t) = 2t` para t ≥ 0. Determine `u(t)` para as ações P, I e D.

**E6 (ZN1).** Um degrau de 4 V na entrada de malha aberta leva a saída de 0 a 10 V. A tangente no ponto de inflexão dá L = 2 ms e T = 10 ms.
a) Determine o modelo `G(s)`.
b) Determine Kp, Ti, Td para P, PI e PID (use a tabela como na prova).
c) Escreva `C(s)` do PID.

**E7 (ZN2, slide 11 do CA05).** `G(s) = 5/(s²+2s+4)`, sensor `H(s) = 50/(s+50)`, atuador `A = 10`. Determine Ku e Pu e os ganhos de um PI. (Dica: monte a equação característica da malha com ganho Kp e use Routh/oscilação sustentada com `s = jω`.)

**E8 (Compensadores).** Classifique e diga o efeito:
a) `(s+1)/(s+10)`
b) `(s+10)/(s+1)`
c) Qual dos dois é parecido com PD e qual com PI?

**E9 (Seleção do ZN).** Para S1 e S2 do slide 12 do CA05, qual método de ZN você usa em cada um e por quê?

---

## 4. Gabarito (tente antes de olhar)

**E1.** a) F (é o sensor; o atuador converte o sinal de controle em ação física). b) V. c) V. d) F (é o polo que está mais perto da origem). e) F (é a saída do atuador; a saída do controlador é a ação de controle).

**E2.** `Y/X = G(F+H)/(1+GFM)`.
`F+H = (s+1)/(s+2)`. `GFM = 10/((s+2)(s+5))`.
`Y/X = [10(s+1)/(s(s+2))] · [(s+2)(s+5)/((s+2)(s+5)+10)] = 10(s+1)(s+5) / ( s(s²+7s+20) )`

**E3.** `G1G2 = 2/((s+1)(s+3))`. `Y/X = 2/((s+1)(s+3)+2) = 2/(s²+4s+5)`.

**E4.**
a) Aumentar Kp e adicionar/aumentar Ki.
b) Diminuir Kp e adicionar/aumentar Kd (reduzir Ki se houver).
c) Adicionar/aumentar Kd e reduzir Ki (ou Kp) para amortecer o sobressinal.

**E5.** P: `u = 0,5·2t = t`. I: `u = 0,5·∫2t dt = 0,5t²`. D: `u = 0,5·d(2t)/dt = 1` (constante).

**E6.** a) K = 10/4 = 2,5. `G(s) = 2,5·e^(−0,002s)/(0,01s+1)`.
b) T/L = 5. P: Kp = 5. PI: Kp = 4,5, Ti = 6,6 ms. PID: Kp = 6, Ti = 4 ms, Td = 1 ms.
c) `C(s) = 6·(1 + 1/(0,004·s) + 0,001·s)`. Obs.: se o professor exigir dividir por K, Kp vira T/(K·L) = 2.

**E7.** Equação característica: `(s²+2s+4)(s+50) + 5·10·50·Kp = 0`, ou seja `s³ + 52s² + 104s + (200 + 2500·Kp) = 0`.
Oscilação sustentada: Routh `52·104 = 200 + 2500·Kp` → **Ku = 5208/2500 ≈ 2,083**.
Frequência: `ω² = 104` → ω ≈ 10,2 rad/s → **Pu = 2π/ω ≈ 0,616 s**.
PI: Kp = 0,45·Ku ≈ **0,94**, Ti = Pu/1,2 ≈ **0,51 s**.

**E8.** a) `|z|=1 < |p|=10` → **avanço**, parecido com **PD**. Acelera a resposta, melhora margem de fase. b) `|p|=1 < |z|=10` → **atraso**, parecido com **PI**. Reduz erro em regime permanente. c) a → PD, b → PI.

**E9.** S1 tem resposta em "S" (sobe e estabiliza sem oscilar) → **ZN1 (curva de reação)**. S2 oscila → **ZN2 (ganho crítico)**.

---

## 5. Checklist de última hora
- [ ] Decorei as duas tabelas ZN (Kp, Ti, Td) e sei quando usar cada uma
- [ ] Sei desenhar a malha e rotular A–F
- [ ] Sei diagnosticar resposta com P/I/D (oscilou → *diminui* Kp)
- [ ] Lead = zero mais perto da origem ≈ PD · Lag = polo mais perto ≈ PI
- [ ] Em diagrama de blocos: resolvo a malha interna, **cancelo fatores**, depois série/paralelo
