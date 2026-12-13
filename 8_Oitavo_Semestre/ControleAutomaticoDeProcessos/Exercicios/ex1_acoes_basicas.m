%% Exercício 1 (slide 16) - Respostas das ações de controle básicas
% Determina as ações ON/OFF, P, I e D para os dois sinais de erro do slide,
% considerando ganhos 0.5 (KP = KI = KD = 0.5 e níveis ON/OFF = +/-0.5).
%
% Os sinais de erro foram reconstruídos a partir do desenho do slide
% (linhas verticais em t = 1, 2, 3 e 3.5). A amplitude do patamar vale 1.
% Se o professor adotou outros valores, basta alterar os vetores abaixo.

clear; clc; close all;

%% Parâmetros
KP = 0.5;          % ganho proporcional
KI = 0.5;          % ganho integral
KD = 0.5;          % ganho derivativo
US = 0.5;          % nível superior do ON/OFF (ligado)
UI = -0.5;         % nível inferior do ON/OFF (use 0 para relé liga/desliga puro)
Delta = 0;         % banda de histerese do ON/OFF (0 = comparador simples)

dt = 1e-3;
t  = (0:dt:4.5)';
tk = [1 2 3 3.5];  % instantes marcados no slide

%% Sinal de erro 1 (gráfico da esquerda)
% rampa 0->1 | patamar 1 | rampa -1 até -0.5 | rampa +0.5 até 0
e1 = zeros(size(t));
e1(t <  1)            = t(t < 1);
e1(t >= 1 & t < 2)    = 1;
e1(t >= 2 & t < 3.5)  = 1 - (t(t >= 2 & t < 3.5) - 2);
e1(t >= 3.5)          = -0.5 + 0.5*(t(t >= 3.5) - 3.5);

%% Sinal de erro 2 (gráfico da direita)
% rampa 1.8->1 | patamar 1 | descida suave (S) até -0.2 | rampa +0.4
e2 = zeros(size(t));
e2(t <  1)            = 1.8 - 0.8*t(t < 1);
e2(t >= 1 & t < 2)    = 1;
idx = t >= 2 & t < 3;
e2(idx)               = 1 - 1.2*(1 - cos(pi*(t(idx) - 2)))/2;
e2(t >= 3)            = -0.2 + 0.4*(t(t >= 3) - 3);

%% Cálculo das ações e gráficos
erros  = {e1, e2};
titulo = {'Sinal de erro 1', 'Sinal de erro 2'};

for n = 1:2
    e = erros{n};

    u_onoff = acao_onoff(e, US, UI, Delta);
    u_P     = KP*e;                       % u_P(t) = KP*e(t)
    u_I     = KI*cumtrapz(t, e);          % u_I(t) = KI*int_0^t e dt
    u_D     = KD*gradient(e, dt);         % u_D(t) = KD*de/dt

    figure('Name', ['Exercício 1 - ' titulo{n}], 'Color', 'w', ...
           'Position', [100+60*n 100 700 820]);
    if exist('theme', 'file'), theme(gcf, 'light'); end   % R2025a+: tema claro
    sinais = {e, u_onoff, u_P, u_I, u_D};
    nomes  = {'Erro e(t)', 'ON/OFF', 'Proporcional  u_P = 0.5 e', ...
              'Integral  u_I = 0.5 \int e dt', 'Derivativa  u_D = 0.5 de/dt'};
    cores  = {[0.85 0.33 0.10], [0 0.45 0.74], [0.47 0.67 0.19], ...
              [0.49 0.18 0.56], [0.64 0.08 0.18]};
    for k = 1:5
        subplot(5,1,k);
        plot(t, sinais{k}, 'Color', cores{k}, 'LineWidth', 1.8); hold on;
        yline(0, 'k-');
        xline(tk, 'r:');
        grid on; ylabel(nomes{k});
        ylim(limites(sinais{k}));
    end
    xlabel('t');
    sgtitle(['Exercício 1 - ' titulo{n} ' (ganhos 0.5)']);
    if ~isfolder('figuras'), mkdir('figuras'); end
    exportgraphics(gcf, fullfile('figuras', sprintf('ex1_erro%d.png', n)), ...
                   'Resolution', 150);

    % Tabela com os valores nos instantes marcados
    tt = [0 tk t(end)]';
    ii = round(tt/dt) + 1;
    Tab = table(tt, e(ii), u_onoff(ii), u_P(ii), u_I(ii), ...
                'VariableNames', {'t', 'e', 'u_ONOFF', 'u_P', 'u_I'});
    fprintf('\n===== %s =====\n', titulo{n});
    disp(Tab);

    % Derivada é constante em cada trecho (exceto no trecho curvo do erro 2)
    fprintf('Ação derivativa (valor no meio de cada trecho):\n');
    lim = [0 tk t(end)];
    for k = 1:numel(lim)-1
        tm = (lim(k) + lim(k+1))/2;
        fprintf('  %.1f < t < %.1f : u_D = %+.3f\n', lim(k), lim(k+1), ...
                u_D(round(tm/dt) + 1));
    end
end

%% Funções locais
function u = acao_onoff(e, US, UI, Delta)
% ON/OFF com banda de histerese Delta (Delta = 0 -> comparador simples).
% Dentro da banda (ou com e = 0) a saída mantém o valor anterior.
u = zeros(size(e));
% estado inicial: o do primeiro erro fora da banda (e(0) = 0 é indefinido)
k0 = find(abs(e) > Delta/2, 1);
if ~isempty(k0) && e(k0) > 0, estado = US; else, estado = UI; end
for k = 1:numel(e)
    if e(k) > Delta/2
        estado = US;
    elseif e(k) < -Delta/2
        estado = UI;
    end
    u(k) = estado;
end
end

function yl = limites(x)
% Limites de eixo com folga, para os gráficos não ficarem colados na borda.
a = min(x); b = max(x);
if a == b, a = a - 1; b = b + 1; end
m = 0.15*(b - a);
yl = [min(a - m, -0.1) max(b + m, 0.1)];
end
