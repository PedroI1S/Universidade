%% Exercício 2 (slide 17) - Qual ação/ganho corrigir em cada resposta?
% Para cada resposta [A]-[D] do slide, o script:
%   1) reproduz o comportamento com um controlador aplicado a uma planta
%      genérica de 3ª ordem G(s) = 1/(s+1)^3 (só para ilustrar);
%   2) aplica a correção indicada e compara as duas respostas ao degrau.
%
% RESPOSTAS:
% [A] Oscila e chega à referência muito devagar (sem erro no final).
%     -> Ganho proporcional alto (oscila) e integral fraca (lenta).
%     -> Adicionar ação DERIVATIVA (amortece) e AUMENTAR KI (acelera o
%        erro nulo), mantendo/reduzindo KP.
% [B] Sobressinal elevado e várias oscilações, mas sem erro em regime.
%     -> Ganhos KP/KI excessivos (PI agressivo).
%     -> REDUZIR KP e KI e/ou ADICIONAR ação DERIVATIVA.
% [C] Oscila e estabiliza abaixo da referência (erro em regime).
%     -> Controle apenas proporcional com ganho alto.
%     -> ADICIONAR INTEGRAL (erro nulo) e DERIVATIVA (amortece), reduzindo KP.
% [D] Resposta amortecida, porém com erro em regime permanente.
%     -> Controle proporcional (ou PD) sem integrador.
%     -> ADICIONAR ação INTEGRAL (PI).

clear; clc; close all;

s = tf('s');
G = 1/(s+1)^3;       % planta didática
Tf = 0.05;           % filtro da derivada (torna o PID realizável)
tt = 0:0.01:30;

% {nome, diagnóstico, [KP KI KD] original, [KP KI KD] corrigido, correção}
casos = {
 'A', 'Oscilatória e lenta, sem erro final', [2.5 0.08 0], [2.5 1.0 2.0], ...
      'Adicionar D e aumentar KI'
 'B', 'Sobressinal alto, sem erro final',    [4.0 1.5  0], [2.5 1.0 2.0], ...
      'Reduzir KP/KI e adicionar D'
 'C', 'Oscilatória com erro em regime',      [5.0 0    0], [2.5 1.0 2.0], ...
      'Adicionar I e D (PID), reduzir KP'
 'D', 'Amortecida com erro em regime',       [1.5 0    0], [1.5 0.3 0  ], ...
      'Adicionar I (PI)'
};

figure('Name', 'Exercício 2', 'Color', 'w', 'Position', [100 100 1100 700]);
if exist('theme', 'file'), theme(gcf, 'light'); end   % R2025a+: tema claro
fprintf('%-4s %-38s %-20s %-20s %-8s %-8s %-8s %-8s\n', 'Caso', 'Diagnóstico', ...
        'Original [KP KI KD]', 'Corrigido', 'Mp0(%)', 'ess0', 'Mp1(%)', 'ess1');
for k = 1:size(casos, 1)
    g0 = casos{k,3};  g1 = casos{k,4};
    T0 = feedback(pid(g0(1), g0(2), g0(3), Tf)*G, 1);
    T1 = feedback(pid(g1(1), g1(2), g1(3), Tf)*G, 1);
    y0 = step(T0, tt);  y1 = step(T1, tt);

    subplot(2, 2, k);
    plot(tt, y0, 'k', 'LineWidth', 2); hold on;
    plot(tt, y1, 'Color', [0 0.45 0.74], 'LineWidth', 2);
    yline(1, '--', 'Color', [0.5 0.5 0.5]);
    grid on; xlim([0 20]); ylim([0 1.8]);
    title(sprintf('[%s] %s', casos{k,1}, casos{k,2}));
    legend(sprintf('Original  K_P=%g K_I=%g K_D=%g', g0), ...
           sprintf('Corrigido K_P=%g K_I=%g K_D=%g', g1), ...
           'Referência', 'Location', 'southeast');
    xlabel('t (s)'); ylabel('y(t)');
    text(0.5, 1.65, ['Correção: ' casos{k,5}], 'FontWeight', 'bold');

    % Sobressinal e erro "final" (em t = 20 s, onde o gráfico termina)
    [Mp0, e0] = indicadores(tt, y0);
    [Mp1, e1] = indicadores(tt, y1);
    fprintf('[%s]  %-38s %-20s %-20s %-8.1f %-8.3f %-8.1f %-8.3f\n', casos{k,1}, ...
            casos{k,2}, mat2str(g0), mat2str(g1), Mp0, e0, Mp1, e1);
end
sgtitle('Exercício 2 - Diagnóstico e correção das respostas [A]-[D]');

if ~isfolder('figuras'), mkdir('figuras'); end
exportgraphics(gcf, fullfile('figuras', 'ex2_respostas.png'), 'Resolution', 150);

%% Funções locais
function [Mp, ess] = indicadores(t, y)
% Sobressinal percentual em relação à referência unitária e erro em t = 20 s.
Mp  = max(0, (max(y) - 1)*100);
ess = 1 - y(find(t >= 20, 1));
end
