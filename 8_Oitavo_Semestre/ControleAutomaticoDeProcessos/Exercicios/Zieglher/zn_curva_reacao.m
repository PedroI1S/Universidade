function r = zn_curva_reacao(modelo, porta, t_step, u_step)
%ZN_CURVA_REACAO  Ziegler-Nichols pelo método da curva de reação.
%
%   r = zn_curva_reacao                      % usa ControleZieglher, Out2, degrau de 1 em t = 1 s
%   r = zn_curva_reacao(modelo, porta, t_step, u_step)
%
%   modelo : nome do modelo Simulink (.slx)
%   porta  : número do Outport com a resposta em MALHA ABERTA (atuador+planta+sensor)
%   t_step : instante em que o degrau é aplicado (s)
%   u_step : amplitude do degrau
%
%   r.K, r.L, r.T : parâmetros do processo
%   r.ganhos      : tabela de Ziegler-Nichols (KP da tabela e KP dividido por K)
%
% Serve para qualquer modelo, desde que:
%   - a saída escolhida seja a resposta a um único degrau, partindo do repouso;
%   - a simulação dure o suficiente para a saída estabilizar (o valor final é y(end));
%   - o processo tenha valor final (não integrador) e não tenha resposta inversa.
% O script avisa quando a curva não tem forma de S (sobressinal, atraso ~0)
% ou quando a saída não estabilizou. Sinais com ruído (dados medidos)
% precisam ser filtrados antes, porque a derivada amplifica o ruído.
% O modelo não é alterado: os ajustes de simulação valem só para esta execução.

if nargin < 1, modelo = 'ControleZieglher'; end
if nargin < 2, porta  = 2; end
if nargin < 3, t_step = 1; end
if nargin < 4, u_step = 1; end

%% Simulação e resposta escolhida
load_system(modelo);
in = Simulink.SimulationInput(modelo);
in = in.setModelParameter('MaxStep', '1e-3', 'RelTol', '1e-8', ...
                          'SaveOutput', 'on', 'OutputSaveName', 'yout', ...
                          'SaveFormat', 'Dataset', 'ReturnWorkspaceOutputs', 'on');
out = sim(in);
sinal = out.yout{porta}.Values;
t = sinal.Time;  y = squeeze(sinal.Data);

%% K, L e T
antes = t < t_step;
if any(antes), y0 = y(find(antes, 1, 'last')); else, y0 = y(1); end
dY = y(end) - y0;                           % variação total da saída
sg = sign(dY);                              % permite processo com ganho negativo
K  = dY/u_step;                             % ganho: variação da saída / degrau

dy = gradient(y, t);
dy(t < t_step) = 0;                         % só depois do degrau
[incl, i] = max(sg*dy);                     % ponto de inflexão = maior derivada
incl = sg*incl;
ti = t(i);  yi = y(i);

tA = ti - (yi - y0)/incl;                   % tangente cruza o valor inicial
tB = ti + (y(end) - yi)/incl;               % tangente cruza o valor final
L  = tA - t_step;                           % atraso (medido a partir do degrau)
T  = tB - tA;                               % tempo de reação

fprintf('Ponto de inflexão: t = %.3f s, y = %.3f, inclinação = %.3f /s\n', ti, yi, incl);
fprintf('K = %.4g\nL = %.4g s\nT = %.4g s\nT/L = %.4g\n\n', K, L, T, T/L);

%% Verificações de validade do método
fim = t >= t(end) - 0.1*(t(end) - t_step);
if max(y(fim)) - min(y(fim)) > 0.02*abs(dY)
    fprintf('Atenção: a saída ainda varia no fim da simulação; aumente o StopTime (K e T ficam errados).\n');
end
Mp = max(sg*(y(t >= t_step) - y(end)))/abs(dY)*100;
if Mp > 2
    fprintf('Atenção: sobressinal de %.1f%% (não é uma curva em S pura); L e T são aproximados.\n', Mp);
end
if L <= 0.05*T
    fprintf(['Atenção: atraso L quase nulo (processo de 1ª ordem sem atraso?);\n' ...
             'o método da curva de reação dá ganhos exagerados neste caso.\n']);
end

%% Tabela de Ziegler-Nichols (curva de reação)
% A tabela do slide considera processo com ganho unitário. Como K ~= 1,
% a regra original divide KP por K: KP = 1.2*T/(K*L) no PID, etc.
tipo = {'P'; 'PI'; 'PID'};
Kp_tabela = [T/L; 0.9*T/L; 1.2*T/L];
Ti = [inf; 3.3*L; 2*L];
Td = [0; 0; 0.5*L];
Kp_div_K = Kp_tabela/K;
ganhos = table(tipo, Kp_tabela, Kp_div_K, Ti, Td, 'VariableNames', ...
               {'Controlador', 'KP_tabela', 'KP_dividido_por_K', 'Ti', 'Td'});
disp(ganhos);

r = struct('K', K, 'L', L, 'T', T, 'ganhos', ganhos);

%% Gráfico no estilo do slide
figure('Name', 'Curva de reação', 'Color', 'w', 'Position', [100 100 800 480]);
if exist('theme', 'file'), theme(gcf, 'light'); end
plot(t, y, 'k', 'LineWidth', 2); hold on;
tt = linspace(tA - 0.15*T, tB + 0.15*T, 50);
plot(tt, yi + incl*(tt - ti), '--', 'Color', [0.64 0.08 0.18], 'LineWidth', 1.5);
yline(y(end), ':', sprintf('K = %.3g', K), 'LabelHorizontalAlignment', 'left');
yline(y0, 'k-');
xline([t_step tA tB], ':', {'degrau', 't_A', 't_B'});
plot(ti, yi, 'o', 'MarkerFaceColor', [0.85 0.33 0.1], 'MarkerEdgeColor', 'none');
ya = y0 - 0.12*dY;                          % altura das setas de L e T
quiver(t_step, ya, L, 0, 0, 'b', 'MaxHeadSize', 0.8);
quiver(tA, ya, T, 0, 0, 'r', 'MaxHeadSize', 0.3);
text(t_step, y0 - 0.22*dY, sprintf('L = %.3f s', L), 'HorizontalAlignment', 'right', 'Color', 'b');
text(tA + T/2, y0 - 0.16*dY, sprintf('T = %.3f s', T), 'HorizontalAlignment', 'center', 'Color', 'r');
ylim(sort([y0 - 0.28*dY, y0 + 1.25*sg*max(sg*(y - y0))]));
xlim([0 min(t(end), tB + 4*T)]);
grid on; xlabel('t (s)'); ylabel(sprintf('y_m (Out%d)', porta));
title('Ziegler-Nichols - curva de reação');
legend(sprintf('y_m (Out%d)', porta), 'Tangente na inflexão', 'Location', 'southeast');

if ~isfolder('figuras'), mkdir('figuras'); end
exportgraphics(gcf, fullfile('figuras', 'zn_curva_reacao.png'), 'Resolution', 150);
end
