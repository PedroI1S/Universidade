# Exercício 3 — Memorial de cálculo do projeto de controle

Este documento explica, passo a passo, os cálculos usados em [ex3_projeto_controle.m](ex3_projeto_controle.m) (slide 18 de *Ações Básicas de Controle Automático*). Todos os números abaixo são os mesmos que o script calcula e imprime.

## Enunciado e dados

> Propor e analisar uma estrutura de controle para o sistema, sabendo que o **atuador possui ganho 100 e saturação 200**, enquanto o **sinal de referência é uma onda trapezoidal com amplitude de 100 Vpp e período de 1 s**.
>
> a) Determine os modelos da planta e do sensor e construa um diagrama para simulação no Simulink.
> b) Analise a resposta com uma ação proporcional de ganho 1 e busque corrigir a saída comparando com a referência.
> c) Inclua termos integral e/ou derivativo para melhorar o comportamento em malha fechada.

| Grandeza | Valor lido no slide |
|---|---|
| Planta: degrau de entrada | 1,9 |
| Planta: valor final da saída | 0,7 |
| Planta: 1º pico | t = 20 ms, y ≈ 1,38 |
| Planta: 2º pico | t = 60 ms, y ≈ 0,99 |
| Sensor: degrau de entrada | 0,8 |
| Sensor: valor final da saída | 1,4 |
| Sensor: ponto marcado | y = 1,1 em t = 2 ms |
| Atuador | ganho $K_a = 100$, saturação $\pm U_{sat} = \pm 200$ |
| Referência | trapézio de ±50 V (100 Vpp), período 1 s |

Os valores dos picos (1,38 e 0,99) não estão escritos no slide. Eles foram medidos no gráfico, usando como escala as linhas de 0,7 e 1,9.

## Estrutura da malha

```
          +------+     +---+      +-----+     +------+     +-----------+     +--------+
 r(t) --->| Nref |---->| Σ |----->| PID |---->|  Ka  |---->| Saturação |---->| Planta |----+---> y(t)
          +------+   + +---+      +-----+     +------+     |   ±200    |     |  Gp(s) |    |
                         ^ -                               +-----------+     +--------+    |
                         |                                                                 |
                         |            +------------+           +----------+                |
                         +------------| Calibração |<----------|  Sensor  |<---------------+
                              ym      |    Kcal    |           |   H(s)   |
                                      +------------+           +----------+
```

- `Nref`: pré-filtro (ganho) na referência. Vale 1 em todos os casos, exceto no b3.
- `Kcal`: ganho de calibração do sensor. Vale 1 no b1 e $1/K_s$ nos demais casos.
- A saturação de ±200 V do atuador também aparece dentro do bloco PID, referida à saída do controlador ($\pm U_{sat}/K_a = \pm 2$). Assim o PID sabe quando o atuador satura e para de integrar (anti-windup do tipo *clamping*).

A função de transferência de malha aberta, usada em toda a análise, é:

$$
L(s) = C(s)\,K_a\,G_p(s)\,H(s)\,K_{cal}
$$

---

## a) Identificação dos modelos

### a.1) Planta — sistema de 2ª ordem subamortecido

A resposta ao degrau oscila e amortece, então o modelo é de 2ª ordem:

$$
G_p(s) = \frac{K_g\,\omega_n^2}{s^2 + 2\zeta\omega_n s + \omega_n^2}
$$

**1. Ganho estático.** É a razão entre a variação da saída e a variação da entrada:

$$
K_g = \frac{\Delta y}{\Delta u} = \frac{0{,}7}{1{,}9} = 0{,}3684
$$

**2. Coeficiente de amortecimento $\zeta$, pelo decremento logarítmico.** Usam-se as amplitudes dos dois primeiros picos, medidas em relação ao valor final:

$$
A_1 = 1{,}38 - 0{,}7 = 0{,}68 \qquad A_2 = 0{,}99 - 0{,}7 = 0{,}29
$$

$$
\delta = \ln\frac{A_1}{A_2} = \ln\frac{0{,}68}{0{,}29} = 0{,}8522
$$

$$
\zeta = \frac{\delta}{\sqrt{4\pi^2 + \delta^2}} = \frac{0{,}8522}{\sqrt{39{,}478 + 0{,}726}} = 0{,}1344
$$

> **Por que não usar só o sobressinal do 1º pico?** O método clássico daria
> $M_p = A_1/0{,}7 = 0{,}9714$ e $\zeta = \dfrac{-\ln M_p}{\sqrt{\pi^2 + \ln^2 M_p}} = 0{,}009$.
> Com esse valor a oscilação duraria mais de 2 s, mas a curva desenhada estabiliza em cerca de 120 ms. O desenho feito à mão não é uma curva de 2ª ordem perfeita, e a razão entre dois picos consecutivos representa melhor a rapidez do amortecimento. Um ajuste por mínimos quadrados da curva digitalizada deu ζ = 0,121 e ωn = 153,8 rad/s, confirmando a ordem de grandeza.

**3. Frequência natural.** A distância entre o 1º pico (20 ms) e o 2º pico (60 ms) é um período da oscilação amortecida:

$$
T_d = 60 - 20 = 40\ \text{ms} \quad\Rightarrow\quad \omega_d = \frac{2\pi}{T_d} = \frac{2\pi}{0{,}040} = 157{,}08\ \text{rad/s}
$$

O instante de pico confere: $t_p = \pi/\omega_d = 20\ \text{ms}$. A frequência natural fica:

$$
\omega_n = \frac{\omega_d}{\sqrt{1 - \zeta^2}} = \frac{157{,}08}{\sqrt{1 - 0{,}1344^2}} = 158{,}52\ \text{rad/s}
$$

**4. Modelo da planta.**

$$
\boxed{G_p(s) = \frac{9257{,}7}{s^2 + 42{,}61\,s + 25127{,}9}}
\qquad (2\zeta\omega_n = 42{,}61;\ \ \omega_n^2 = 25127{,}9;\ \ K_g\omega_n^2 = 9257{,}7)
$$

Os polos da planta são $s = -21{,}3 \pm j157{,}1$.

**5. Validação.** O modelo acerta o instante dos picos, o período e o valor final. O 1º pico do modelo é
$0{,}7\,(1 + e^{-\pi\zeta/\sqrt{1-\zeta^2}}) = 1{,}157$, abaixo do 1,38 desenhado, pelo motivo explicado acima. O tempo de acomodação (2%) do modelo é $4/(\zeta\omega_n) = 188\ \text{ms}$.

![Modelos x pontos do slide](figuras/ex3a_modelos.png)

### a.2) Sensor — sistema de 1ª ordem

A saída sobe sem sobressinal até o valor final, então o modelo é de 1ª ordem:

$$
H(s) = \frac{K_s}{\tau s + 1}, \qquad y(t) = y_{ss}\left(1 - e^{-t/\tau}\right)
$$

**1. Ganho estático.**

$$
K_s = \frac{1{,}4}{0{,}8} = 1{,}75
$$

**2. Constante de tempo.** Isolando $\tau$ na expressão de $y(t)$ e usando o ponto marcado ($y = 1{,}1$ em $t_1 = 2$ ms):

$$
\tau = \frac{-t_1}{\ln\!\left(1 - \dfrac{y_1}{y_{ss}}\right)} = \frac{-2\ \text{ms}}{\ln(1 - 0{,}7857)} = \frac{-2\ \text{ms}}{-1{,}5404} = 1{,}298\ \text{ms}
$$

O ponto de 1,1 não é o ponto de 63,2% (que seria 0,885). Por isso usa-se a expressão completa, e não a leitura direta de $\tau$ no gráfico.

**3. Modelo do sensor.**

$$
\boxed{H(s) = \frac{1{,}75}{1{,}298\times10^{-3}\,s + 1}}
$$

O polo do sensor está em $1/\tau = 770\ \text{rad/s}$, cerca de 4,9 vezes mais rápido que a planta. Mesmo assim ele não é desprezível: na frequência de ressonância da planta ele atrasa a fase em $\arctan(\omega_n\tau) = \arctan(0{,}206) = 11{,}6°$. É esse atraso que torna a malha instável com ganho alto, como mostra o item b.

### a.3) Atuador e referência

- Atuador: ganho $K_a = 100$ seguido de saturação em ±200 V.
- Referência: trapézio de ±50 V com rampas de 0,1 s. O slide não dá a duração das rampas, então essa é uma escolha do projeto. Pontos de um período:
  `t = [0 0.05 0.45 0.55 0.95 1]` e `r = [0 50 50 -50 -50 0]`.
  A inclinação das rampas é $100\ \text{V}/0{,}1\ \text{s} = 1000\ \text{V/s}$.
- Para manter a saída em 50 V em regime, a planta precisa receber $U = 50/K_g = 135{,}7\ \text{V}$. Esse valor está abaixo de 200 V, então o atuador consegue, em princípio, levar a saída até a referência. O máximo possível em regime é $y = 200 \cdot K_g = 73{,}7\ \text{V}$.

### a.4) Diagrama Simulink

O diagrama `ex3_malha_controle.slx` é gerado por [ex3_cria_simulink.m](ex3_cria_simulink.m), com os blocos da figura da seção "Estrutura da malha". Todos os parâmetros dos blocos são variáveis (`Kg`, `zeta`, `wn`, `Ks`, `tau`, `Ka`, `Usat`, `Kp`, `Ki`, `Kd`, `Nf`, `Nref`, `Kcal`, `ref_t`, `ref_y`, `Tsim`). Por isso o mesmo diagrama serve para todos os casos b1 a c2, só mudando as variáveis.

---

## b) Ação proporcional

Com $C(s) = K_P$, o ganho DC total da malha é:

$$
K = K_P\,K_a\,K_g\,K_s\,K_{cal}
= \begin{cases}
64{,}47\,K_P & (K_{cal} = 1,\ \text{sem calibração})\\[2pt]
36{,}84\,K_P & (K_{cal} = 1/K_s,\ \text{com calibração})
\end{cases}
$$

### b.1) $K_P = 1$, sem correção

$K = 64{,}47$. Os polos de malha fechada são:

$$
s = -1409{,}5 \qquad s = +298{,}3 \pm j900
$$

Há dois polos no semiplano direito, então **a malha é instável**. Na simulação a saída não cresce sem limite porque o atuador satura em ±200 V. O resultado é uma **oscilação sustentada (ciclo limite)**, com o atuador batendo nos dois limites o tempo todo.

### b.2) Qual o maior ganho possível? — Critério de Routh

Com o ganho DC total $K$, a equação característica $1 + L(s) = 0$ fica:

$$
(\tau s + 1)(s^2 + 2\zeta\omega_n s + \omega_n^2) + K\omega_n^2 = 0
$$

$$
\underbrace{\tau}_{a_3}\,s^3
+ \underbrace{(1 + 2\zeta\omega_n\tau)}_{a_2}\,s^2
+ \underbrace{(2\zeta\omega_n + \omega_n^2\tau)}_{a_1}\,s
+ \underbrace{\omega_n^2(1 + K)}_{a_0} = 0
$$

Com os números identificados:

| Coeficiente | Valor |
|---|---|
| $a_3 = \tau$ | $1{,}2983\times10^{-3}$ |
| $a_2 = 1 + 2\zeta\omega_n\tau$ | $1{,}0553$ |
| $a_1 = 2\zeta\omega_n + \omega_n^2\tau$ | $75{,}235$ |
| $a_0 = \omega_n^2(1+K)$ | $25127{,}9\,(1+K)$ |

Tabela de Routh:

| | | |
|---|---|---|
| $s^3$ | $a_3$ | $a_1$ |
| $s^2$ | $a_2$ | $a_0$ |
| $s^1$ | $\dfrac{a_2 a_1 - a_3 a_0}{a_2}$ | 0 |
| $s^0$ | $a_0$ | |

Para a malha ser estável, a primeira coluna não pode trocar de sinal. A condição que limita o ganho vem da linha $s^1$:

$$
a_2 a_1 > a_3 a_0
\;\Rightarrow\;
1{,}0553 \cdot 75{,}235 > 1{,}2983\times10^{-3}\cdot 25127{,}9\,(1 + K)
\;\Rightarrow\;
79{,}40 > 32{,}62\,(1 + K)
$$

$$
\boxed{K_{crit} = 1{,}434}
$$

No ganho crítico, a oscilação tem frequência dada pela linha $s^2$:
$\omega = \sqrt{a_1/a_3} = 240{,}7\ \text{rad/s}$ (38,3 Hz).

O ganho proporcional crítico depende de haver ou não calibração:

$$
K_{P,crit} = \frac{1{,}434}{64{,}47} = 0{,}0222\ \ (\text{sem calibração})
\qquad
K_{P,crit} = \frac{1{,}434}{36{,}84} = 0{,}0389\ \ (\text{com calibração})
$$

O $K_P = 1$ do enunciado é **45 vezes maior** que o crítico. O script confere esse valor com `allmargin`, que dá a mesma margem de ganho.

### b.3) Correção 1 — calibrar o sensor ($K_{cal} = 1/K_s$)

O sensor tem ganho 1,75, ou seja, ele "enxerga" a saída 75% maior do que ela é. Sem correção, a malha leva a **medida** até a referência, e a saída real fica em $r/1{,}75$. Com um ganho $K_{cal} = 1/K_s = 0{,}571$ na realimentação, a medida passa a estar na mesma escala da saída. Assim é possível comparar $y$ diretamente com $r$.

### b.4) Correção 2 — reduzir $K_P$ para ter margem de ganho

Escolheu-se $K_P = K_{P,crit}/3$, o que dá uma margem de ganho de 3 (9,5 dB):

$$
K_P = \frac{0{,}0389}{3} = 0{,}01298
\qquad
K_l = K_P K_a K_g = 0{,}01298 \cdot 100 \cdot 0{,}3684 = 0{,}478
$$

Os polos de malha fechada são $-785$ e $-13{,}7 \pm j190{,}4$. A malha é estável, mas o par complexo tem $\zeta \approx 0{,}07$. Por isso aparecem pequenas oscilações a cada canto do trapézio.

**Erro em regime.** Com controle só proporcional, não há integrador na malha e a saída não chega à referência:

$$
\frac{y_{ss}}{r} = \frac{K_l}{1 + K_l} = 0{,}324
\qquad
e_{ss} = \frac{1}{1 + K_l} = 0{,}677 = 67{,}7\%
$$

No patamar de 50 V, isso significa um erro de $0{,}677 \cdot 50 = 33{,}8\ \text{V}$. A simulação dá 33,82 V.

### b.5) Correção 3 — pré-filtro na referência

Para compensar o erro estático, multiplica-se a referência por:

$$
N_{ref} = \frac{1 + K_l}{K_l} = \frac{1{,}478}{0{,}478} = 3{,}091
\quad\Rightarrow\quad
y_{ss} = N_{ref}\,\frac{K_l}{1+K_l}\,r = r
$$

Na simulação o erro no fim dos patamares cai para 0,01 V. Essa correção, porém, **não é robusta**:

- ela só vale se $K_g$ for exatamente o do modelo;
- uma perturbação na planta só é reduzida pelo fator $1/(1 + K_l)$, ou seja, 68% dela continua aparecendo na saída;
- a ressonância pouco amortecida continua lá.

A solução correta é colocar um integrador na malha (item c).

![Controle proporcional](figuras/ex3b_proporcional.png)

---

## c) Ações integral e derivativa

### c.0) O que limita o projeto: a ressonância da planta

Com $\zeta = 0{,}134$, na frequência $\omega_n$ o módulo da planta normalizada é amplificado em:

$$
\left|\frac{G_p(j\omega_n)}{K_g}\right| = \frac{1}{2\zeta} = 3{,}72\ \ (11{,}4\ \text{dB})
$$

Nessa frequência a fase da planta já é −90°, e o sensor tira mais 11,6°. Qualquer controlador que tenha ganho apreciável perto de 158 rad/s leva a malha perto de −180° com módulo alto, e a malha oscila. Existem então duas saídas:

1. **PI**: manter o ganho do controlador muito baixo perto de $\omega_n$ (resposta lenta).
2. **PID**: usar a ação derivativa para cancelar (amortecer) a ressonância e poder aumentar muito o ganho.

### c.1) Controlador PI (dominado pela integral)

$$
C(s) = K_P + \frac{K_I}{s}, \qquad K_P = 0{,}002,\ \ K_I = 0{,}3
$$

**Critério usado.** O módulo da malha na ressonância deve ficar bem abaixo de 1:

$$
|C(j\omega_n)| = \sqrt{K_P^2 + \left(\frac{K_I}{\omega_n}\right)^2} = \sqrt{0{,}002^2 + 0{,}00189^2} = 2{,}75\times10^{-3}
$$

$$
|L(j\omega_n)| \approx |C(j\omega_n)| \cdot 36{,}84 \cdot \frac{1}{2\zeta} \cdot \frac{1}{\sqrt{1 + (\omega_n\tau)^2}}
= 2{,}75\times10^{-3} \cdot 36{,}84 \cdot 3{,}72 \cdot 0{,}980 = 0{,}37
$$

O zero do PI fica em $K_I/K_P = 150\ \text{rad/s}$. Abaixo disso o controlador é praticamente um integrador puro.

**Margens** (via `allmargin`): margem de ganho 11,85 dB (em 175 rad/s) e margem de fase 92,3° (em 11,1 rad/s).

**Velocidade.** Em baixa frequência $L(s) \approx K_v/s$, com:

$$
K_v = K_I K_a K_g = 0{,}3 \cdot 36{,}84 = 11{,}05\ \text{s}^{-1}
$$

O polo dominante de malha fechada fica em $s = -10{,}6$, ou seja, uma constante de tempo de cerca de 95 ms. Os demais polos são $-772$ e $-15{,}1 \pm j161{,}3$. A ressonância continua com $\zeta \approx 0{,}09$: o PI não a amortece, apenas evita excitá-la.

**Resultado.** O erro no fim dos patamares cai para 0,82 V, graças ao integrador. Mas o sistema **não acompanha as rampas**: o erro de seguimento de rampa seria $1000/K_v = 90\ \text{V}$, maior que a própria amplitude. Por isso o erro RMS continua alto (24,5 V).

### c.2) Controlador PID com cancelamento dos polos da planta

**Ideia.** Colocar os dois zeros do PID exatamente sobre os polos complexos da planta. Na forma paralela:

$$
C(s) = K_P + \frac{K_I}{s} + K_D s = \frac{K_D s^2 + K_P s + K_I}{s}
$$

Impondo que o numerador seja proporcional ao denominador da planta:

$$
K_D s^2 + K_P s + K_I = \frac{K_I}{\omega_n^2}\left(s^2 + 2\zeta\omega_n s + \omega_n^2\right)
\quad\Rightarrow\quad
\boxed{K_D = \frac{K_I}{\omega_n^2}} \qquad \boxed{K_P = \frac{2\zeta K_I}{\omega_n}}
$$

**Malha resultante.** A ressonância some da malha e só sobram o integrador e o sensor:

$$
L(s) = \frac{K_I(s^2 + 2\zeta\omega_n s + \omega_n^2)}{\omega_n^2\,s}
\cdot K_a \cdot \frac{K_g\,\omega_n^2}{s^2 + 2\zeta\omega_n s + \omega_n^2}
\cdot \frac{K_s}{\tau s + 1} \cdot \frac{1}{K_s}
= \frac{K_v}{s(\tau s + 1)}, \qquad K_v = K_a K_g K_I = 36{,}84\,K_I
$$

A malha fechada é um sistema de 2ª ordem padrão:

$$
T(s) = \frac{K_v}{\tau s^2 + s + K_v}
\quad\Rightarrow\quad
\omega_{n,cl} = \sqrt{\frac{K_v}{\tau}}, \qquad \zeta_{cl} = \frac{1}{2\sqrt{K_v\tau}}
$$

**Escolha de $K_I$.** Para $\zeta_{cl} \ge 0{,}707$ (sobressinal ≤ 4,3%) é preciso:

$$
K_v\tau \le 0{,}5 \;\Rightarrow\; K_v \le 385\ \text{s}^{-1} \;\Rightarrow\; K_I \le 10{,}5
$$

Escolheu-se $K_I = 8$, com alguma folga:

| Grandeza | Cálculo | Valor |
|---|---|---|
| $K_v$ | $36{,}84 \cdot 8$ | 294,7 s⁻¹ |
| $K_v\tau$ | $294{,}7 \cdot 1{,}298\times10^{-3}$ | 0,383 |
| $\zeta_{cl}$ | $1/(2\sqrt{0{,}383})$ | 0,808 |
| $\omega_{n,cl}$ | $\sqrt{294{,}7/1{,}298\times10^{-3}}$ | 476 rad/s |
| Sobressinal | $e^{-\pi\zeta_{cl}/\sqrt{1-\zeta_{cl}^2}}$ | 1,3% |
| Erro durante a rampa | $1000/K_v$ | 3,4 V |

**Frequência de cruzamento e margem de fase** (analítico, PID ideal). De $|L(j\omega_c)| = 1$:

$$
\tau^2\omega_c^4 + \omega_c^2 - K_v^2 = 0
\;\Rightarrow\;
\omega_c^2 = \frac{-1 + \sqrt{1 + 4\tau^2K_v^2}}{2\tau^2}
\;\Rightarrow\;
\omega_c = 277{,}3\ \text{rad/s}
$$

$$
MF = 90° - \arctan(\omega_c\tau) = 90° - \arctan(0{,}360) = 70{,}2°
$$

**Ganhos finais:**

$$
K_P = \frac{2 \cdot 0{,}1344 \cdot 8}{158{,}52} = 0{,}01357
\qquad
K_I = 8
\qquad
K_D = \frac{8}{25127{,}9} = 3{,}184\times10^{-4}
$$

**Filtro da derivada.** Uma derivada pura não é realizável e amplifica ruído. Por isso o bloco PID usa $K_D\,\dfrac{N s}{s + N}$ com $N = 5000\ \text{rad/s}$, cerca de 18 vezes a frequência de cruzamento. Com o filtro o cancelamento deixa de ser exato e as margens ficam:

- margem de fase = **65,5°** (em 281 rad/s), contra 70,2° no caso ideal;
- margem de ganho = **25,7 dB** (em 1956 rad/s).

Os polos de malha fechada ficam em $-5053$ (polo do filtro), $-356 \pm j309{,}5$ (par dominante, $\zeta \approx 0{,}75$) e $-24{,}0 \pm j157{,}5$. Esse último par está quase em cima dos zeros do controlador ($-21{,}3 \pm j157{,}1$). Um polo e um zero tão próximos formam um dipolo, cuja contribuição para a resposta é desprezível.

**Verificação do atuador.**

- No patamar de 50 V: $U = 50/K_g = 135{,}7\ \text{V} < 200\ \text{V}$.
- Nos cantos do trapézio, a derivada do erro muda 1000 V/s. A contribuição derivativa é então $K_D \cdot 1000 \cdot K_a \approx 32\ \text{V}$ a mais.
- Na simulação, o maior valor de $|U|$ é 136,6 V. O atuador **não satura** em regime.

**Robustez.** O cancelamento depende do modelo identificado. Para testar, a planta foi trocada pela do ajuste por mínimos quadrados ($\zeta = 0{,}121$, $\omega_n = 153{,}8$ rad/s). As margens praticamente não mudam: margem de ganho 26,2 dB e margem de fase 64,7°. O cancelamento ficou imperfeito, mas o dipolo que sobra continua próximo e com pouco efeito.

![PI e PID](figuras/ex3c_pi_pid.png)

---

## Resumo dos resultados

Resultados simulados no Simulink, medidos no 2º período (1 s ≤ t ≤ 2 s) para descartar o transitório inicial:

| Caso | $K_P$ | $K_I$ | $K_D$ | Erro RMS (V) | Erro no fim do patamar alto (V) | $\max\lvert U\rvert$ (V) |
|---|---|---|---|---|---|---|
| b1 — P, $K_P = 1$ | 1 | 0 | 0 | 60,6 (instável) | — | 200 (saturado) |
| b2 — P + calibração | 0,01298 | 0 | 0 | 31,5 | 33,8 | 45 |
| b3 — P + calibração + $N_{ref}$ | 0,01298 | 0 | 0 | 1,28 | −0,01 | 139 |
| c1 — PI | 0,002 | 0,3 | 0 | 24,5 | 0,82 | 134 |
| c2 — PID | 0,01357 | 8 | 3,18×10⁻⁴ | **0,93** | **−0,02** | 137 |

## Conclusões

1. O $K_P = 1$ proposto é cerca de 45 vezes maior que o ganho crítico. A causa é o ganho de malha alto ($K_a K_g K_s = 64{,}5$), somado à ressonância pouco amortecida da planta e ao atraso de fase do sensor.
2. Com controle só proporcional e ganho seguro, o erro em regime é de cerca de 68%. O pré-filtro corrige esse erro apenas nominalmente, sem robustez.
3. O integrador (PI) zera o erro em regime. Porém, sem ação derivativa, a ressonância obriga a usar ganhos muito baixos, e a resposta fica lenta demais para as rampas de 0,1 s.
4. A ação derivativa, com os zeros do PID sobre os polos da planta, amortece a ressonância. Isso permite multiplicar o ganho integral por cerca de 27 (de 0,3 para 8). O resultado é erro RMS abaixo de 1 V, sobressinal de cerca de 1%, margem de fase de 65° e o atuador sempre abaixo da saturação.

## Como reproduzir

1. Rode `ex3_projeto_controle` no MATLAB (é preciso Control System Toolbox e Simulink). O script identifica os modelos, gera o `ex3_malha_controle.slx`, simula todos os casos e salva as figuras em `figuras/`.
2. Ao final, os ganhos do PID (c2) ficam no workspace, e o modelo pode ser simulado pelo botão **Run**. Para ver outro caso, altere as variáveis na Command Window. Por exemplo, para o b1:

```matlab
Kp = 1; Ki = 0; Kd = 0; Kcal = 1; Nref = 1;
```

> **Atenção:** rodar o script recria o `.slx`, e alterações feitas à mão no diagrama se perdem.
