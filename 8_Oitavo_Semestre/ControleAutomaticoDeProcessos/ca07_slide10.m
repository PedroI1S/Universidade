%% CA07 - Slide 10: simulacao de controle em tempo discreto
% Execute este arquivo pelo botao Run do MATLAB.
% Nao requer toolboxes: cada bloco e calculado por equacoes de diferencas.
%
% C(z) = 0.9*(z - 0.8)/(z - 1)
% G(z) = 0.3*z/((z - 0.5)*(z - 0.2))
% S(z) = 0.2/(z - 0.8)
%
% Dividindo numeradores e denominadores pela maior potencia de z:
% C(z) = (0.9 - 0.72*z^-1)/(1 - z^-1)
% G(z) = 0.3*z^-1/(1 - 0.7*z^-1 + 0.1*z^-2)
% S(z) = 0.2*z^-1/(1 - 0.8*z^-1)
%
% As equacoes de diferencas sao, com sinais nulos para n < 0:
% y[n]  = 0.7*y[n-1] - 0.1*y[n-2] + 0.3*u[n-1]
% ym[n] = 0.8*ym[n-1] + 0.2*(y[n-1] + ruido[n-1])
% e[n]  = x[n] - ym[n]
% u[n]  = u[n-1] + 0.9*e[n] - 0.72*e[n-1]
%
% O ruido e somado ANTES do sensor. O amostrador e considerado ideal:
% os sinais ja estao na mesma taxa de amostragem, portanto ym = ys.

clear; clc; close all;

%% Parametros e sinais de entrada
Ts = 0.1;
Tq = 10;
amplitude = 5;
tempo_final = 30;
sigma_ruido = 0.02*amplitude;

N = round(tempo_final/Ts) + 1;
t = (0:N-1)*Ts;
amostras_periodo = round(Tq/Ts);
assert(abs(amostras_periodo*Ts - Tq) < 1e-10 && ...
       mod(amostras_periodo, 2) == 0, ...
       'Tq deve conter um numero par inteiro de amostras.');

% Duas posicoes extras representam n = -2 e n = -1, antes de t = 0.
% Assim, o indice k = 3 do MATLAB representa a amostra n = 0.
idx = 3:N+2;
x = zeros(1, N+2);
ruido = zeros(1, N+2);
y = zeros(1, N+2);
ym = zeros(1, N+2);
e = zeros(1, N+2);
u = zeros(1, N+2);

% Exatamente 50 amostras em 5 V e 50 amostras em 0 V por periodo.
% Usar contagem inteira evita ambiguidades nas transicoes da onda.
x(idx) = amplitude*(mod(0:N-1, amostras_periodo) < amostras_periodo/2);

rng(7, 'twister');          % permite repetir o mesmo experimento
ruido(idx) = sigma_ruido*randn(1, N);

%% Simulacao iterativa da malha fechada
for k = idx
    % Planta: depende do controle anterior, pois G(z) tem um atraso.
    y(k) = 0.7*y(k-1) - 0.1*y(k-2) + 0.3*u(k-1);

    % Sensor: filtra a soma da saida com o ruido, com um atraso.
    ym(k) = 0.8*ym(k-1) + 0.2*(y(k-1) + ruido(k-1));

    % Comparador e controlador: o controle usa o erro da amostra atual.
    e(k) = x(k) - ym(k);
    u(k) = u(k-1) + 0.9*e(k) - 0.72*e(k-1);
end

%% Remover o preenchimento inicial: todos os sinais ficam alinhados com t
x = x(idx);
ruido = ruido(idx);
y = y(idx);
ym = ym(idx);
e = e(idx);
u = u(idx);
yr = y + ruido;            % entrada do sensor
ys = ym;                   % saida do sensor = realimentacao amostrada

%% Graficos solicitados
fig = figure('Name', 'CA07 - Slide 10', 'Color', 'w', ...
             'Position', [100 100 1100 750]);
if exist('theme', 'file'), theme(fig, 'light'); end

subplot(2, 2, 1);
stairs(t, x, 'k--', 'LineWidth', 1.3); hold on;
stairs(t, y, 'b', 'LineWidth', 1.2);
grid on; xlabel('Tempo [s]'); ylabel('Amplitude [V]');
title('Referencia e saida'); legend('x[n]', 'y[n]', 'Location', 'best');

subplot(2, 2, 2);
stairs(t, u, 'Color', [0.85 0.33 0.10], 'LineWidth', 1.2);
grid on; xlabel('Tempo [s]'); ylabel('u[n]');
title('Acao de controle');

subplot(2, 2, 3);
stairs(t, yr, 'Color', [0.65 0.65 0.65]); hold on;
stairs(t, ym, 'Color', [0.47 0.67 0.19], 'LineWidth', 1.3);
grid on; xlabel('Tempo [s]'); ylabel('Amplitude [V]');
title('Entrada do sensor e realimentacao');
legend('y[n] + ruido[n]', 'ym[n]', 'Location', 'best');

subplot(2, 2, 4);
stairs(t, e, 'Color', [0.49 0.18 0.56], 'LineWidth', 1.2);
grid on; xlabel('Tempo [s]'); ylabel('e[n] [V]');
title('Erro: e[n] = x[n] - ym[n]');

sgtitle('Malha fechada: Ts = 0.1 s, onda quadrada 0-5 V, Tq = 10 s');

fprintf('Simulacao: %d amostras, Ts = %.2f s, duracao = %.1f s.\n', ...
        N, Ts, t(end));
fprintf('Ruido gaussiano: media teorica zero, desvio padrao = %.2f V.\n', ...
        sigma_ruido);
fprintf('Para comparar sem ruido, altere sigma_ruido para 0 e execute novamente.\n');
