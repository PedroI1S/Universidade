# Revisão P2 – Controle Automático de Processos

Baseado nos slides CA07–CA11 e na P2 do semestre passado (fotos em `Prova Semestre passado/`).
Todas as contas abaixo foram conferidas no MATLAB.

| # | Tópico que cai | Slides | Questão da prova antiga |
|---|---|---|---|
| 1 | Dada uma instrução, encontrar a **função de referência** | CA07 (ex. 3), CA08 (slide 17) | Q4 (referência) |
| 2 | Modelagem do **ADC** e **ZOH → PWM** | CA08 (slides 4–9, 11–16) | Q4 (PWM+ADC) |
| 3 | **Fechar a malha** com amostradores | CA09 (slides 11–17), CA11 (ex. 2) | Q2 |
| 4 | **PID** contínuo → equações discretas | CA10 (slides 6–8) | Q4 (controle) |
| 5 | **Jury**: faixa de K para estabilidade | CA11 (slides 6–9) | Q1 |
| + | Discretização Forward + equação de diferenças | CA07 (Forward/Backward/Tustin) | Q3 |

Estrutura da prova antiga: Q1 Jury (3,0) · Q2 FTMF com amostradores (2,0) · Q3 Forward + polos + equação de diferenças (3,0) · Q4 programa MATLAB: Referência / Discretização / Controle / PWM+ADC (2,0, 0,5 cada).

---

## 1. Função de referência

### Sinais básicos (aparecem no cabeçalho da prova)
- **Impulso:** `δ(k) = 1 se k = 0; 0 se k ≠ 0`
- **Degrau:** `u(k) = 1 se k ≥ 0; 0 se k < 0`
- **Rampa:** `r(k) = k se k ≥ 0; 0 se k < 0`

Deslocar no tempo: `u(k − N)` liga em k = N. Qualquer forma de onda "quadrada/trapezoidal" é **soma de degraus e rampas deslocados**.

### Receita: forma de onda → expressão
1. Leia os níveis e os instantes de cada mudança.
2. Cada **salto** de ΔA em t₀ vira `ΔA·u(t − t₀)`.
3. Cada **início de rampa** com inclinação m vira `m·r(t − t₀)`. Para **parar** a rampa, some `−m·r(t − t₁)`.
4. Converta tempo em amostras: `N = t/Ts`.

### Receita: expressão → forma de onda (o que o professor costuma dar)
`X(z) = Z{ A · Σ (−1)^k u(n − N·k) }`, com k = 0, 1, 2, …

Expandindo: `A·u(n) − A·u(n−N) + A·u(n−2N) − …` → liga A em 0, desliga em N, liga em 2N…
**Onda quadrada de amplitude A, período 2N amostras, metade ligada.**

Exemplos dos slides:
- CA07 ex. 3: `Z{5·Σ(−1)^k u(n−50k)}` → 5 para n = 0…49, 0 para n = 50…99, período de 100 amostras.
- CA08 ex. 1: `Z{6 + 12·Σ(−1)^k u(n−50k)}` → **18** para n = 0…49 e **6** para n = 50…99 (o 6 é o offset). Com Ts = 0,1 ms, o período é de 10 ms.

Código no padrão do professor (contador `kq`):
```matlab
x(k) = 18;                 % nível alto = offset + A
if kq > 49, x(k) = 6; end  % metade baixa (offset)
kq = kq + 1;
if kq > 99, kq = 0; end    % período = 2N = 100 amostras
```

### Prova antiga, Q4: forma de onda do gráfico
Lendo o gráfico: 8 de 0 a 10 ms, 20 de 10 a 25 ms, rampa de 20 para 8 entre 25 e 30 ms, 8 até 40 ms, e repete com **período de 30 ms**.

Expressão (t em ms, um período):
`ref(t) = 8 + 12·u(t−10) − 2,4·r(t−25) + 2,4·r(t−30)`, com inclinação 12/5 = 2,4 por ms.
Em amostras (Ts = 0,1 ms): saltos em k = 100, rampa de k = 250 a 300, inclinação 0,24 por amostra, período de 300 amostras.

```matlab
tm = mod(t(k), 30e-3);               % tempo dentro do período
if tm < 10e-3,     ref(k) = 8;
elseif tm < 25e-3, ref(k) = 20;
else,              ref(k) = 20 - 12*(tm-25e-3)/5e-3;   % rampa 20 -> 8
end
```

---

## 2. Modelagem do PWM e do ADC

### Cadeia completa (CA08 slide 2)
`Planta (contínuo) → Sensor/condicionamento → S/H + A/D → Controlador digital C(z) → DAC + ZOH ou PWM → Planta`

### ZOH (retentor de ordem zero)
- Mantém `u(t) = u(k)` durante todo o intervalo `kTs ≤ t < (k+1)Ts`.
- Largura fixa (Ts) e **amplitude variável**. A energia por período é a área `A_k = u(k)·Ts`.
- Função de transferência: `ZOH(s) = (1 − e^(−sT))/s`.
- Planta com ZOH: `G(z) = (1 − z⁻¹)·Z{G(s)/s}`. É o que o `c2d(G,T,'zoh')` faz.

### ZOH → PWM (ponto principal desta parte)
- PWM: **amplitude fixa E**, **largura d(k) variável**.
- Igualar as energias: `A_ZOH = A_PWM → u(k)·Ts = d(k)·E`
- **Largura em tempo:** `d(k) = u(k)·Ts / E`
- **Largura em contagens** (P subdivisões por período): `d(k) = u(k)·P / E`
- Se u(k) puder ser negativo: `d(k) = |u(k)|·P/E` e `su = sign(u(k))` dá a polaridade.

### Superdiscretização (como simular o "contínuo")
- O controle roda com `Tsd` (índice k). A planta e o sensor rodam com `Tsc = Tsd/P` (índice kc), com P > 10.
- **P** sai da resolução do PWM: `P = 2^(bits do PWM)` **ou** `P = Ts / resolução_em_tempo`.
  - Prova antiga: Ts = 100 µs e resolução de 100 ns → **P = 1000**.
- **Planta e sensor são discretizados com Tsc** (`c2d(P, Ts/P)`), não com Ts.
- Índice: `kc = k·P + cc`, com cc = 1…P.
- Comparador: `PWM(kc) = E se cc ≤ d(k)`, senão `0`.

### Etapas do ADC (CA08 slides 12–15)
| Etapa | O que faz | Modelo no código |
|---|---|---|
| 1. Transdutor | Grandeza física → tensão (ganho K) | `yng(kc) = K*y(kc)` |
| 2. Filtro F(s) | Limita banda e ruído | equação de diferenças com Tsc |
| 3. Offset | Ajusta para a faixa do ADC | `yns(kc) = yf(kc) + offset` |
| 4. Amostragem | Pega o último valor do laço kc | `ynsT(k) = yns(kc)` |
| 5. Retenção | Mantém constante durante a conversão | `ynsR(kc..kc+P) = ynsT(k)` |
| 6. Quantização | Nível digital mais próximo (2ⁿ níveis) | `ymQ(k) = round(v*2^n/EAD)` |
| 7. Reconversão | Volta para a unidade da grandeza | `ym(k+1) = (ymQ/2^n*EAD − offset)/K` |

- Ganho típico do condicionamento: `K = EAD / (máximo da saída)`. Na prova: `K = 3/30 = 0,1`.
- Resolução (LSB) do ADC de 10 bits em 0–3 V: `3/1024 ≈ 2,93 mV`. O erro de quantização é proporcional a `2⁻ⁿ`.

**Exemplo numérico:** y = 17,3 V, K = 0,1 → v = 1,73 V → `ymQ = round(1,73·1024/3) = 591` → `ym = 591/1024·3/0,1 = 17,31 V`.

---

## 3. Fechar a malha com amostradores

### Regras (CA09)
1. **Entrada amostrada:** `Y(s) = G(s)·X*(s)` → `Y(z) = G(z)·X(z)`.
2. **Entrada não amostrada:** `Y*(s) = [G(s)X(s)]* = GX(z)` e **GX(z) ≠ G(z)·X(z)**.
3. **Cascata com amostrador entre os blocos:** `G(z)·H(z)` (transformadas separadas).
4. **Cascata sem amostrador entre os blocos:** `GH(z) = Z{G(s)·H(s)}`. **Primeiro multiplica em s, depois transforma.**
5. Atalho: **FTMF = FTD / (1 + FTMA)**, em que cada trecho contínuo entre dois amostradores vira **uma** transformada Z.

### Receita passo a passo
1. Marque onde estão os amostradores (δT). Cada amostrador "fecha" um bloco contínuo.
2. Escreva o erro: `E(s) = X(s) − (sinal realimentado)`.
3. Substitua as saídas em função de `E*(s)`.
4. Aplique a transformada estrela (o que já está com * sai da estrela).
5. Isole `E*` e substitua em `Y`.

**Caso clássico:** amostrador só no erro, G na direta e H na realimentação:
`Y(z)/X(z) = G(z) / (1 + GH(z))`

**Com controlador digital:** `Y(z)/X(z) = C(z)·G(z) / (1 + C(z)·GH(z))`

> Atenção: na resolução do CA11, o professor usa a **transformada Z direta** de G(s), sem ZOH (por exemplo, `3/(s+3) → 3z/(z − e^(−3T))`). Só use `(1 − z⁻¹)Z{G/s}` quando o diagrama tiver um ZOH. No MATLAB, `c2d(G,T,'impulse')` devolve `T·Z{G}`, então não use isso para conferir.

### Tabela Z mínima
| G(s) | G(z) = Z{G(s)} |
|---|---|
| 1/s | z/(z − 1) |
| 1/(s + a) | z/(z − e^(−aT)) |
| 1/s² | Tz/(z − 1)² |
| 1/((s+a)(s+b)) | [1/(b−a)]·z(e^(−aT) − e^(−bT)) / ((z − e^(−aT))(z − e^(−bT))) |

Para `1/((s+a)(s+b))`, use frações parciais: `1/(b−a)·[1/(s+a) − 1/(s+b)]`.

### Prova antiga, Q2 resolvida
Diagrama: x → δT → (+) → C(z) → G(s) → y; e y → H(s) → δT → (−).
`C(z) = K`, `G(s) = 3/(s+1)`, `H(s) = (s+1)/(s²+5s+6)`, `Ts = 0,1 s`.

1. Erro amostrado; G(s) tem entrada amostrada, então **G(z)** sozinho na direta.
2. Entre a saída de C(z) e o amostrador da realimentação, **G e H estão em cascata sem amostrador**, então **GH(z)**.
3. `FTMF = K·G(z) / (1 + K·GH(z))`

**G(z):** `3/(s+1) → 3z/(z − e^(−0,1)) = 3z/(z − 0,9048)`

**GH(z):** `G(s)H(s) = 3(s+1)/((s+1)(s+2)(s+3)) = 3/((s+2)(s+3))` ← **cancela (s+1)!**
`= 3·[1/(s+2) − 1/(s+3)] → GH(z) = 3z(e^(−0,2) − e^(−0,3)) / ((z − e^(−0,2))(z − e^(−0,3)))`
`GH(z) = 0,2337z / ((z − 0,8187)(z − 0,7408)) = 0,2337z / (z² − 1,5595z + 0,6065)`

**FTMF como razão de polinômios:**
```
Y(z)       3Kz·(z² − 1,5595z + 0,6065)
---- = -------------------------------------------------
X(z)   (z − 0,9048)·(z² + (0,2337K − 1,5595)z + 0,6065)
```

**Bônus (tópico 5 na mesma questão):** o polo 0,9048 é estável. Pela equação de 2ª ordem:
- `P(1) > 0`: `0,0470 + 0,2337K > 0` → K > −0,201
- `P(−1) > 0`: `3,1661 − 0,2337K > 0` → K < 13,55
- `|a₂| < 1`: 0,6065 < 1 ✓
- **Faixa: −0,201 < K < 13,55** (conferido com `pole()` no MATLAB)

---

## 4. PID digital: equações na forma correta

### Do contínuo ao discreto (CA10 slides 6–8)
PID contínuo: `u(t) = K·[ e(t) + (1/Ti)∫e dt + Td·de/dt ]`

Discretizando (integral trapezoidal, derivada por diferença):
`PID(z) = U(z)/E(z) = KP + KI·1/(1 − z⁻¹) + KD·(1 − z⁻¹)`

| Ganho discreto | Em K, Ti, Td | Em Kp, Ki, Kd (forma paralela) |
|---|---|---|
| **KP** | `K − K·T/(2Ti)` | `Kp − Ki·T/2` |
| **KI** | `K·T/Ti` | `Ki·T` |
| **KD** | `K·Td/T` | `Kd/T` |

Conversão entre as formas: `Kp = K`, `Ki = K/Ti`, `Kd = K·Td`.

> Pegadinha: o termo `−K·T/(2Ti)` aparece porque a integral trapezoidal "carrega" meio termo proporcional. Na prova, use a tabela acima, que é a do slide 7.

### Equações de diferenças (o que vai no código)
```matlab
e(k)  = ref(k) - ym(k);
uP(k) = KP*e(k);
uI(k) = uI(k-1) + KI*e(k);
uD(k) = KD*(e(k) - e(k-1));
u(k)  = uP(k) + uI(k) + uD(k);
% + saturação: u(k) = min(max(u(k), Umin), Umax)
```

### Forma "uma equação só" (razão de polinômios)
`PID(z) = [ (KP+KI+KD)z² − (KP+2KD)z + KD ] / [ z(z − 1) ]`
`u(k) = u(k−1) + (KP+KI+KD)e(k) − (KP+2KD)e(k−1) + KD·e(k−2)`

### Prova antiga, Q4: números
Kp = 0,5, Ki = 320, Kd = 0,002 e Ts = 1/10 kHz = 100 µs:
- `KI = 320·1e−4 = 0,032`
- `KP = 0,5 − 0,032/2 = 0,484`
- `KD = 0,002/1e−4 = 20`

Note como o KD fica grande quando Ts é pequeno, e o KI fica pequeno. É isso que o slide pede para "analisar o efeito do tempo de amostragem nos ganhos".

---

## 5. Estabilidade por Jury

### Condição
Sistema estável ⇔ **todos os polos** (raízes do denominador da FTMF) com `|z| < 1`. Os zeros não importam.
- 1ª e 2ª ordem: dá para calcular as raízes direto (Bhaskara).
- 3ª ordem ou mais: Jury (ou Routh com `z = (w+1)/(w−1)`).

### Algoritmo
Escreva `P(z) = a₀zⁿ + a₁zⁿ⁻¹ + … + aₙ`, com **a₀ > 0** (se precisar, multiplique tudo por −1).

| Condição | Teste |
|---|---|
| **C1** | `|aₙ| < a₀` |
| **C2** | `P(1) > 0` |
| **C3** | `P(−1) > 0` se n é **par**; `P(−1) < 0` se n é **ímpar** |
| **C4** | Tabela de Jury: `|bₙ₋₁| > |b₀|`, `|cₙ₋₂| > |c₀|`, … até a linha de 3 termos |

**Tabela de Jury:** a linha 1 é `aₙ … a₀` e a linha 2 é `a₀ … aₙ`.
`b_k = det[ aₙ  aₙ₋₁₋ₖ ; a₀  aₖ₊₁ ] = aₙ·aₖ₊₁ − a₀·aₙ₋₁₋ₖ`, com k = 0…n−1.
Repita com os b's para obter os c's, até sobrar um polinômio de 2ª ordem.

**Atalho para n = 2** (`z² + a₁z + a₂`): `|a₂| < 1`, `P(1) > 0` e `P(−1) > 0`. Não precisa de C4.

**Fórmulas prontas para n = 3** (`a₀z³ + a₁z² + a₂z + a₃`):
- `b₀ = a₃a₁ − a₀a₂`
- `b₂ = a₃² − a₀²`
- C4: `|b₂| > |b₀|`

Conferido com o exemplo do slide: `a = [1 −1,1 −0,1 0,2]` → b₀ = −0,12 e b₂ = −0,96.

**Caso limite:** se alguma condição dá **= 0** (por exemplo, P(1) = 0), há polo **sobre** o círculo unitário, e o sistema é **criticamente estável**.

### Como achar a faixa de K
Aplique C1–C4 com K como variável. Cada condição vira uma desigualdade em K. A **faixa final é a interseção** de todas. Em C4 com módulo, resolva os dois lados: `−|b₂| < b₀ < |b₂|`.

### Prova antiga, Q1 resolvida
`G(z) = (L·b₁·z + 0,5) / (a₁·R·z² + a₂·L·z + z³ + 0,3)`, com R = 2 Ω, a₁ = 0,1/Ω, a₂ = 250/H e b₁ = 0,2/H.

1. **Ordene o denominador** (a pegadinha está aqui: z³ vem escrito no meio):
   `P(z) = z³ + 0,2z² + 250L·z + 0,3`, com a₀ = 1, a₁ = 0,2, a₂ = 250L e a₃ = 0,3.
2. **C1:** |0,3| < 1 ✓ (não depende de L)
3. **C2:** `P(1) = 1,5 + 250L > 0` → L > −0,006
4. **C3** (n = 3, ímpar): `P(−1) = −1 + 0,2 − 250L + 0,3 = −0,5 − 250L < 0` → L > −0,002
5. **C4:**
   - `b₀ = a₃a₁ − a₀a₂ = 0,06 − 250L`
   - `b₂ = a₃² − a₀² = 0,09 − 1 = −0,91`
   - `|0,06 − 250L| < 0,91` → `−0,91 < 0,06 − 250L < 0,91` → **L < 0,00388** e L > −0,0034
6. **Interseção:** `−0,002 < L < 0,00388 H`. Fisicamente L > 0, então **0 < L < 3,88 mH**.

Conferência no MATLAB: com L = 3,87 mH, max|z| = 0,9989; com L = 3,89 mH, max|z| = 1,0011 ✓. O L = 2 mH da Q4 está dentro da faixa.

### Exercício do CA11 resolvido
`Y/X = 1/(1 − 0,6z⁻¹ − 0,3z⁻² + Kz⁻³)`. Multiplique por z³: `P(z) = z³ − 0,6z² − 0,3z + K`.
- C1: |K| < 1
- C2: `0,1 + K > 0` → K > −0,1
- C3: `−1,3 + K < 0` → K < 1,3
- C4: `b₀ = −0,6K + 0,3` e `b₂ = K² − 1`, então `1 − K² > |0,3 − 0,6K|`
  - Para K ≤ 0,5: `K² − 0,6K − 0,7 < 0` → K > −0,589
  - Para K > 0,5: `K² + 0,6K − 1,3 < 0` → K < 0,879
- **Faixa: −0,1 < K < 0,879** ✓ (MATLAB)

O primeiro sistema do mesmo exercício, `1/(1 − 0,6z⁻¹ − 0,8z⁻² + 0,7z⁻³ + 0,2z⁻⁴)`, é **estável**: os polos têm módulos 0,971, 0,971, 0,893 e 0,237.

---

## 6. Discretização Forward/Backward/Tustin + equação de diferenças (caiu na Q3)

| Método | Substituição | Observação |
|---|---|---|
| **Forward** (Euler) | `s = (z − 1)/T` | Pode **desestabilizar** (z = 1 + Ts) |
| **Backward** | `s = (z − 1)/(Tz)` | Sempre estável |
| **Tustin** (trapezoidal) | `s = (2/T)(z − 1)/(z + 1)` | Mapeia o semiplano esquerdo exatamente no círculo unitário |

O Forward dá grau(den) > grau(num), então `y(k+1)` sai **explícito**, só em função de amostras passadas.

### Prova antiga, Q3 resolvida
`G(s) = (s+2)/(s(s²+s+2))`, com T = 0,5 → `s = (z−1)/0,5 = 2(z−1)`.
- Numerador: `2(z−1) + 2 = 2z`
- `s² + s + 2 = 4(z−1)² + 2(z−1) + 2 = 4z² − 6z + 4`
- Denominador: `2(z−1)(4z² − 6z + 4) = 8z³ − 20z² + 20z − 8`

**a)** `G(z) = 0,25z / (z³ − 2,5z² + 2,5z − 1) = 0,25z / ((z − 1)(z² − 1,5z + 1))`
- Polos: **z = 1** e **z = 0,75 ± j0,661**, todos com **|z| = 1**, ou seja, **sobre o círculo unitário**.
- Atalho: cada polo vira `z = 1 + T·s`. Os polos de G(s) são s = 0 e s = −0,5 ± j1,323, que viram z = 1 e z = 0,75 ± j0,661.
- Interpretação: o sistema contínuo tem polo na origem, e o Forward ainda empurrou os polos complexos (estáveis em s) para a fronteira. **Criticamente estável.** É um exemplo de como o Forward piora a estabilidade.

**b)** `Y(z)(z³ − 2,5z² + 2,5z − 1) = 0,25z·U(z)` → `y(k+3) = 2,5y(k+2) − 2,5y(k+1) + y(k) + 0,25u(k+1)`
Deslocando 2 amostras para trás:
**`y(k+1) = 2,5y(k) − 2,5y(k−1) + y(k−2) + 0,25u(k−1)`**

---

## 7. Programa da Q4 (MATLAB)

Arquivo pronto e testado: [q4_simulacao_pid_pwm_adc.m](q4_simulacao_pid_pwm_adc.m). Ele roda em cerca de 5 s e gera [q4_resultado.png](q4_resultado.png).

Esqueleto para a prova (uma linha por item que vale nota):
```matlab
%% Parâmetros
Ts=1/10e3; P=round(Ts/100e-9); Tsc=Ts/P; E=30; Q=2^10; EAD=3; Kcc=EAD/E;
N=round(0.3/Ts);
%% Discretização (c2d + tfdata)          <- [Discretização 0,5]
Gd=c2d(G,Tsc); [ng,dg]=tfdata(Gd,'v');
Hd=c2d(H,Tsc); [nh,dh]=tfdata(Hd,'v');
%% PID discreto
KI=Ki*Ts; KP=Kp-KI/2; KD=Kd/Ts;
for k=3:N
  % Referência (seção 1)                <- [Referência 0,5]
  % PID: e, uP, uI, uD, u + saturação   <- [Controle 0,5]
  d(k)=round(u(k)*P/E);                 % ZOH -> PWM   <- [PWM+ADC 0,5]
  for cc=1:P
    kc=k*P+cc;
    if cc<=d(k), pwm(kc)=E; else, pwm(kc)=0; end
    y(kc)=-dg(2)*y(kc-1)+ng(1)*pwm(kc)+ng(2)*pwm(kc-1);    % planta
    ys(kc)=-dh(2)*ys(kc-1)+nh(1)*Kcc*y(kc)+nh(2)*Kcc*y(kc-1); % sensor
  end
  ymQ(k)=round(min(max(ys(kc),0),EAD)*Q/EAD);  % ADC
  ym(k+1)=(ymQ(k)/Q*EAD)/Kcc;
end
% gráficos: stairs(t,e) e stairs(t,ym)
```

> Sobre a planta: o enunciado diz "planta conforme questão 3, com L = 2 mH", o que não fecha com esta versão da prova (na versão das fotos, o L está na Q1). O programa usa G(s) = 3/(s+1) da Q2 só para rodar. Com τ = 1 s, a saída não acompanha uma referência de período 30 ms (fica saturada subindo), mas a **estrutura** é o que vale nota. Para trocar a planta, mude só `G` e `H`.

---

## 8. Checklist de pegadinhas

- [ ] Ordenar o polinômio em potências **decrescentes** antes do Jury (a Q1 vem embaralhada).
- [ ] Polinômio em z⁻¹? Multiplique por zⁿ antes de aplicar o Jury.
- [ ] a₀ precisa ser positivo.
- [ ] C3 muda com a paridade de n: **par → P(−1) > 0**; **ímpar → P(−1) < 0**.
- [ ] Faixa de K = **interseção** de todas as condições.
- [ ] GH(z) é `Z{G(s)H(s)}`, e **não** `G(z)·H(z)`. Multiplique em s primeiro (e veja se cancela algo).
- [ ] Sem ZOH no diagrama → transformada Z direta. Com ZOH → `(1 − z⁻¹)Z{G/s}`.
- [ ] Planta e sensor discretizados com **Tsc = Ts/P**, não com Ts.
- [ ] PWM: `d = u·P/E` (contagens) ou `d = u·Ts/E` (tempo).
- [ ] ADC: limitar a entrada a 0–EAD, `round(v·2ⁿ/EAD)` e depois voltar à unidade original.
- [ ] PID: `KP = Kp − Ki·T/2`, `KI = Ki·T`, `KD = Kd/T`.
- [ ] Equação de diferenças: isolar o termo de maior índice (y(k+1) ou y(k)).

---

## 9. Exercícios para treinar (respostas no fim)

1. **Jury:** ache a faixa de K para `P(z) = z³ + 0,5z² + Kz + 0,2`.
2. **Malha + Jury (CA11 ex. 2, diagrama de baixo):** x → δT → C(z) = K → G(s) = 3/(s+3) → y; y → H(s) = 8/(s+8) → δT → F(z) = 0,2/(z − 0,8) → (−). Ts = 0,1 s. Ache a FTMF e a faixa de K.
3. **PID:** K = 2, Ti = 0,01 s, Td = 1 ms e T = 100 µs. Ache KP, KI, KD e escreva u(k).
4. **PWM:** u(k) = 12 V, E = 24 V, Ts = 100 µs e PWM de 8 bits. Ache d(k) em contagens e o tempo ligado.
5. **Referência:** esboce `Z{6 + 12·Σ(−1)^k u(n − 50k)}` e escreva o código.
6. **Forward:** discretize `G(s) = 1/(s+30)` com T = 0,1 s. O resultado é estável? (exercício proposto no CA07)

### Respostas
1. C2: K > −1,7. C3: −0,3 − K < 0 → K > −0,3. C4: `b₀ = 0,1 − K`, `b₂ = −0,96` → −0,86 < K < 1,06. **Faixa: −0,3 < K < 1,06** ✓
2. `FTMF = K·G(z)/(1 + K·F(z)·GH(z))`, com `G(z) = 3z/(z − 0,7408)` e `GH(z) = 1,3991z/((z − 0,7408)(z − 0,4493))`.
   `P(z) = (z − 0,8)(z − 0,7408)(z − 0,4493) + 0,2798K·z = z³ − 1,9901z² + (1,2850 + 0,2798K)z − 0,2663`.
   Jury: C2 → K > −0,102; C4: `b₀ = −0,7550 − 0,2798K`, `|b₂| = 0,9291` → K < 0,622. **Faixa: −0,102 < K < 0,622** ✓
3. KP = 2 − 2·1e−4/0,02 = **1,99**; KI = 2·1e−4/0,01 = **0,02**; KD = 2·1e−3/1e−4 = **20**. `u(k) = 1,99e(k) + [uI(k−1) + 0,02e(k)] + 20(e(k) − e(k−1))`.
4. P = 2⁸ = 256 → d = 12·256/24 = **128 contagens** → tempo ligado = 12·100 µs/24 = **50 µs** (razão cíclica de 50%).
5. 18 para n = 0…49, 6 para n = 50…99, repetindo (período de 100 amostras). O código está na seção 1.
6. `z − 1 = 0,1·(−30)` → polo em **z = −2**, então |z| > 1 e o resultado é **instável**, embora G(s) seja estável. É o defeito clássico do Forward: precisa de T < 2/30 ≈ 0,067 s.
