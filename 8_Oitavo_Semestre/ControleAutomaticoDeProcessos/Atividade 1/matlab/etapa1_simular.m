%% Etapa 1 — Simulação ("telas do osciloscópio" do slide 5)
% Runs Etapa1_Condicionamento.slx once per firmware mode and plots:
%   Atividade 2 (modo 1): (1) signal to be measured, (2) ADC input,
%                         (3) MCU PWM, (4) filtered output
%   Atividade 3 (modos 2 e 3): filtered output vs. the reference generated
%                         in the MCU (sine and trapezoid)
% Uses the parameters in etapa1_params.mat, so a re-run of etapa1_projeto
% is picked up even before the model is rebuilt.

here = fileparts(mfilename('fullpath'));
mdl  = 'Etapa1_Condicionamento';
if ~isfile(fullfile(here, [mdl '.slx'])), etapa1_modelo; end
S   = load(fullfile(here, 'etapa1_params.mat'));
prm = S.prm;
load_system(fullfile(here, [mdl '.slx']));

modos = [1 2 3];
in = Simulink.SimulationInput.empty;
for i = 1:numel(modos)
    in(i) = Simulink.SimulationInput(mdl);
    in(i) = in(i).setVariable('prm', prm, 'Workspace', mdl);
    in(i) = in(i).setBlockParameter([mdl '/Modo do firmware'], 'Value', num2str(modos(i)));
end
tic
res = sim(in, 'ShowProgress', 'off');
fprintf('3 simulações em %.1f s\n', toc);

sig = @(r, name) r.logsout.get(name).Values;
ms  = @(ts) 1e3*ts.Time;

%% Atividade 2: the four oscilloscope screens
r = res(1);
v1 = sig(r, 'v_medido'); v2 = sig(r, 'v_adc'); v3 = sig(r, 'pwm'); v4 = sig(r, 'v_saida');
adc_dr = sig(r, 'adc_dr');

fig1 = figure('Name', 'Atividade 2', 'Position', [100 100 800 900]);
theme(fig1, 'light');
tl = tiledlayout(4, 1, 'TileSpacing', 'compact');
title(tl, 'Atividade 2: aquisição pelo ADC e geração do PWM (simulação)');

nexttile; plot(ms(v1), v1.Data, 'LineWidth', 1.2); grid on;
ylabel('V'); title('(1) Sinal a ser medido');

nexttile; plot(ms(v2), v2.Data, 'LineWidth', 1.2); grid on;
ylabel('V'); title(strrep(sprintf('(2) Entrada do ADC (%.1f–%.1f V)', prm.chain.offset, ...
    prm.chain.offset + prm.chain.gain*prm.spec.Vin_fs), '.', ','));

t0 = 4e-3;                                   % 10 PWM periods starting at t0
w  = v3.Time >= t0 & v3.Time <= t0 + 10*prm.mcu.Ts;
t3 = ms(v3);
nexttile; stairs(t3(w), v3.Data(w), 'LineWidth', 1.2); grid on;
xlim(1e3*[t0, t0 + 10*prm.mcu.Ts]); ylim([-0.3 3.6]); ylabel('V');
title(sprintf('(3) PWM do microcontrolador (detalhe: 10 períodos a partir de %g ms)', 1e3*t0));

nexttile; plot(ms(v4), v4.Data, 'LineWidth', 1.2); hold on;
plot(ms(v2), v2.Data, '--', 'LineWidth', 1); grid on;
ylim([0 3.3]); ylabel('V'); xlabel('Tempo (ms)'); title('(4) Sinal de saída filtrado');
legend('saída filtrada', 'entrada do ADC', 'Location', 'north', 'Orientation', 'horizontal');

%% Atividade 3: references generated in the MCU
fig2 = figure('Name', 'Atividade 3', 'Position', [150 150 800 600]);
theme(fig2, 'light');
tl = tiledlayout(2, 1, 'TileSpacing', 'compact');
title(tl, 'Atividade 3: sinal de tempo discreto gerado no microcontrolador (simulação)');
nomes = {'', 'Senoide (N = 400 amostras, 50 Hz)', 'Trapézio (N = 400 amostras, 50 Hz)'};
for i = 2:3
    ccr = sig(res(i), 'ccr1');
    vo  = sig(res(i), 'v_saida');
    nexttile;
    stairs(ms(ccr), double(ccr.Data)/prm.mcu.ARR*prm.mcu.Vdd, 'LineWidth', 1); hold on;
    plot(ms(vo), vo.Data, 'LineWidth', 1.2); grid on;
    ylim([0 3.3]); ylabel('V'); title(nomes{i});
    legend('referência: CCR1/ARR · 3,3 V', 'saída filtrada', 'Location', 'north', 'Orientation', 'horizontal');
end
xlabel('Tempo (ms)');

%% Numbers for the report
settled = @(ts) ts.Data(ts.Time > 5e-3);
fprintf('\nAtividade 2:\n');
fprintf('  entrada do ADC: %.4f a %.4f V (projeto: %.4f a %.4f V)\n', min(v2.Data), max(v2.Data), ...
    prm.chain.offset, prm.chain.offset + prm.chain.gain*prm.spec.Vin_fs);
fprintf('  códigos do ADC: %d a %d\n', min(adc_dr.Data), max(adc_dr.Data));
fprintf('  saída filtrada (t > 5 ms): %.3f a %.3f V\n', min(settled(v4)), max(settled(v4)));

% Ripple on the trapezoid's high level: 2nd cycle, high level from 25 to 30 ms
vo = sig(res(3), 'v_saida');
w  = vo.Time > 28e-3 & vo.Time < 29.5e-3;     % after the ramp transient has settled
fprintf('Atividade 3: ondulação no patamar alto do trapézio = %.1f mV pico a pico\n', ...
    1e3*(max(vo.Data(w)) - min(vo.Data(w))));

fig_dir = fullfile(here, 'figuras');
exportgraphics(fig1, fullfile(fig_dir, 'etapa1_sim_atividade2.pdf'), 'ContentType', 'vector');
exportgraphics(fig2, fullfile(fig_dir, 'etapa1_sim_atividade3.pdf'), 'ContentType', 'vector');
