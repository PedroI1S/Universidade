# Atividade do slide 10 — CA07

Abra `ca07_slide10.m` no MATLAB e clique em **Run**. O script calcula os blocos dentro de um laço e mostra quatro gráficos. Não precisa de Simulink nem de toolboxes.

## 1. Transformar os blocos em equações de diferenças

Com condições iniciais nulas, multiplicar um sinal por `z^-1` representa atrasá-lo uma amostra. Cada amostra dura `Ts = 0,1 s`.

**Controlador**

```text
C(z) = U(z)/E(z) = 0,9(z - 0,8)/(z - 1)
     = (0,9 - 0,72z^-1)/(1 - z^-1)

U(z)(1 - z^-1) = E(z)(0,9 - 0,72z^-1)

u[n] = u[n-1] + 0,9e[n] - 0,72e[n-1]
```

**Atuador + planta**

```text
G(z) = Y(z)/U(z) = 0,3z/((z - 0,5)(z - 0,2))
     = 0,3z^-1/(1 - 0,7z^-1 + 0,1z^-2)

y[n] = 0,7y[n-1] - 0,1y[n-2] + 0,3u[n-1]
```

**Sensor e realimentação**

O ruído é somado à saída antes de passar pelo sensor: `yr[n] = y[n] + ruido[n]`.

```text
S(z) = Ys(z)/Yr(z) = 0,2/(z - 0,8)
     = 0,2z^-1/(1 - 0,8z^-1)

ys[n] = 0,8ys[n-1] + 0,2(y[n-1] + ruido[n-1])
```

Com amostragem ideal e todos os sinais calculados na mesma taxa, `ym[n] = ys[n]`. O comparador calcula `e[n] = x[n] - ym[n]`.

## 2. Gerar a referência e o ruído

A referência fica em 5 V durante 5 s e em 0 V durante os próximos 5 s. Como `Ts = 0,1 s`, são 50 amostras em cada nível e 100 amostras por período. Ela começa em 5 V no instante zero.

O enunciado descreve o ruído como “2% X(z)”. Seguindo o exemplo do slide 11, interpretamos isso como ruído gaussiano de média zero e **desvio padrão fixo de 2% de 5 V**, isto é, `0,1 V`:

```matlab
ruido = 0.1*randn(1, N);
```

Isso permite valores positivos e negativos e mantém o ruído ativo quando a referência está em zero. O valor 0,1 V é o desvio padrão, e não um limite máximo. O script fixa a semente aleatória para reproduzir a mesma simulação.

## 3. Entender a ordem do laço

Em cada amostra, calculamos:

1. A saída da planta com o controle da amostra anterior.
2. A realimentação com a saída e o ruído da amostra anterior.
3. O erro atual entre a referência e a realimentação.
4. O controle atual, que atuará na próxima amostra da planta.

Os atrasos vêm das funções de transferência. Não se acrescenta um atraso extra ao amostrador.

O MATLAB começa os índices em 1. Para acessar os dois valores anteriores sem índices inválidos, o script reserva duas posições iniciais nulas; o índice 3 representa `n = 0`. Essas duas posições são removidas antes de fazer os gráficos.

## 4. Interpretar os gráficos

- **Saída:** deve acompanhar a onda quadrada, com transitórios nas mudanças de nível. O atraso do sensor pode produzir ultrapassagem do valor de referência.
- **Controle:** reage às mudanças de referência e às perturbações na medição. Não há saturação do atuador no modelo; valores negativos de controle são permitidos.
- **Realimentação:** corresponde à saída com ruído depois de passar pela dinâmica do sensor, que tem ganho estático unitário e atenua variações rápidas.
- **Erro:** usa a medição `ym[n]`, e não diretamente a saída `y[n]`. Em cada patamar, tende a valores próximos de zero, com flutuações devidas ao ruído.

Para comparar, execute novamente com `sigma_ruido = 0`. Para observar mais períodos, aumente `tempo_final`.
