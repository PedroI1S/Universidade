%% Etapa 1 — Figuras do relatório (IEEEtran, uma coluna)
% Same content as etapa1_projeto/etapa1_simular, but drawn at the final
% printed size (column width, 8 pt text) so nothing gets shrunk in LaTeX.
% Output: ../relatorio/figuras/*.pdf (vector)

here = fileparts(mfilename('fullpath'));
mdl  = 'Etapa1_Condicionamento';
S    = load(fullfile(here, 'etapa1_params.mat'));
prm  = S.prm;
out_dir = fullfile(here, '..', 'relatorio', 'figuras');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

W  = 8.6;                                   % [cm] column width (A4, 1.65 cm margins)
FS = 8;                                     % [pt]
C  = [0 0.447 0.741; 0.85 0.325 0.098; 0.3 0.3 0.3];

%% Simulations: mode 1 (ADC -> PWM), 2 (sine), 3 (trapezoid)
load_system(fullfile(here, [mdl '.slx']));
in = Simulink.SimulationInput.empty;
for m = 1:3
    in(m) = Simulink.SimulationInput(mdl);
    in(m) = in(m).setVariable('prm', prm, 'Workspace', mdl);
    in(m) = in(m).setBlockParameter([mdl '/Modo do firmware'], 'Value', num2str(m));
end
res = sim(in, 'ShowProgress', 'off');
sig = @(r, name) r.logsout.get(name).Values;
ms  = @(ts) 1e3*ts.Time;

%% Fig. 1: Atividade 2, the four oscilloscope screens
r  = res(1);
v1 = sig(r, 'v_medido'); v2 = sig(r, 'v_adc'); v3 = sig(r, 'pwm'); v4 = sig(r, 'v_saida');
[fig, tl] = new_fig(W, 11, 4, FS);

ax = nexttile(tl); plot(ax, ms(v1), v1.Data, 'Color', C(1,:), 'LineWidth', 1);
style(ax, '(1) Sinal medido (gerador)', [0 10.5], FS); xticklabels(ax, {});

ax = nexttile(tl); plot(ax, ms(v2), v2.Data, 'Color', C(1,:), 'LineWidth', 1);
style(ax, '(2) Entrada do ADC (PA1)', [0 3], FS); xticklabels(ax, {});

% PWM: 10 periods near the triangle peak (the full window is a solid block)
t0 = 8e-3;
w  = v3.Time >= t0 & v3.Time <= t0 + 10*prm.mcu.Ts;
ax = nexttile(tl); stairs(ax, 1e3*v3.Time(w), v3.Data(w), 'Color', C(1,:), 'LineWidth', 0.8);
style(ax, sprintf('(3) PWM em PA8 (10 períodos a partir de %g ms)', 1e3*t0), [-0.3 3.6], FS);
xlim(ax, 1e3*[t0, t0 + 10*prm.mcu.Ts]);

ax = nexttile(tl); hold(ax, 'on');
plot(ax, ms(v4), v4.Data, 'Color', C(2,:), 'LineWidth', 1);
plot(ax, ms(v2), v2.Data, '--', 'Color', C(1,:), 'LineWidth', 0.8);
style(ax, '(4) Saída filtrada (RC-RC)', [0 3], FS); xlabel(ax, 'Tempo (ms)');
lg = legend(ax, {'saída filtrada', 'entrada do ADC'}, 'Orientation', 'horizontal', ...
    'FontSize', FS - 1, 'Box', 'off');
lg.Layout.Tile = 'south';
export(fig, fullfile(out_dir, 'sim_atividade2.pdf'));

%% Fig. 2: Atividade 3, sine and trapezoid references
[fig, tl] = new_fig(W, 7.2, 2, FS);
names = {'', 'Senoide (N = 400, 50 Hz)', 'Trapézio (N = 400, 50 Hz)'};
for m = 2:3
    ccr = sig(res(m), 'ccr1');
    vo  = sig(res(m), 'v_saida');
    ax  = nexttile(tl); hold(ax, 'on');
    stairs(ax, ms(ccr), double(ccr.Data)/prm.mcu.ARR*prm.mcu.Vdd, 'Color', C(1,:), 'LineWidth', 0.8);
    plot(ax, ms(vo), vo.Data, 'Color', C(2,:), 'LineWidth', 1);
    style(ax, names{m}, [0 3], FS);
    if m == 2
        xticklabels(ax, {});
        lg = legend(ax, {'V_{ref}(k)·3,3/4095', 'saída filtrada'}, ...
            'Orientation', 'horizontal', 'FontSize', FS - 1, 'Box', 'off');
        lg.Layout.Tile = 'north';
    end
end
xlabel(ax, 'Tempo (ms)');
export(fig, fullfile(out_dir, 'sim_atividade3.pdf'));

%% Fig. 3: Bode magnitude of the output filter (no Sallen-Key in Etapa 1)
f_     = prm.filt;
H_filt = tf(1, [f_.R4*f_.C4*f_.R3*f_.C3, f_.R4*f_.C4 + f_.R3*f_.C3 + f_.R4*f_.C3, 1]);
f  = logspace(1, 5, 1000);
[fig, tl] = new_fig(W, 4.6, 1, FS);
ax = nexttile(tl);
semilogx(ax, f, 20*log10(abs(squeeze(freqresp(H_filt, 2*pi*f)))), 'Color', C(2,:), 'LineWidth', 1);
xlim(ax, [f(1) f(end)]);
xline(ax, prm.gen.f, ':', sprintf('%g Hz', prm.gen.f), 'FontSize', FS - 1, 'HandleVisibility', 'off');
xline(ax, prm.filt.f3dB, ':', 'f_{-3dB}', 'FontSize', FS - 1, 'HandleVisibility', 'off');
xline(ax, prm.mcu.f_pwm, ':', 'f_{PWM}', 'FontSize', FS - 1, 'HandleVisibility', 'off');
style(ax, '', [-80 10], FS);
xlabel(ax, 'Frequência (Hz)'); ylabel(ax, 'Magnitude (dB)');
export(fig, fullfile(out_dir, 'bode_filtro_saida.pdf'));

%% Fig. 4: static transfer, input -> ADC volts and codes
[fig, tl] = new_fig(W, 4.6, 1, FS);
ax  = nexttile(tl);
vin = linspace(0, prm.spec.Vin_fs, 200);
vad = prm.chain.offset + prm.chain.gain*vin;
yyaxis(ax, 'left');  plot(ax, vin, vad, 'LineWidth', 1); ylabel(ax, 'V_{ADC} (V)'); ylim(ax, [0 3.3]);
yyaxis(ax, 'right'); plot(ax, vin, floor(vad/prm.adc.lsb), '--', 'LineWidth', 0.8);
ylabel(ax, 'Código (12 bits)'); ylim(ax, [0 4095]);
yticks(ax, unique([0 prm.adc.code_min prm.adc.code_max 4095]));
set(ax, 'FontSize', FS); grid(ax, 'on'); xlabel(ax, 'Tensão medida V_{in} (V)');
export(fig, fullfile(out_dir, 'transferencia_dc.pdf'));

close_system(mdl, 0);
fprintf('Figuras do relatório salvas em %s\n', out_dir);

%% Local functions
function [fig, tl] = new_fig(w, h, rows, fs)
fig = figure('Units', 'centimeters', 'Position', [2 2 w h], 'Color', 'w', 'Visible', 'off');
theme(fig, 'light');
tl = tiledlayout(fig, rows, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
set(fig, 'DefaultAxesFontSize', fs, 'DefaultTextFontSize', fs);
end

function style(ax, ttl, yl, fs)
grid(ax, 'on'); box(ax, 'on'); ylim(ax, yl); ylabel(ax, 'V');
set(ax, 'FontSize', fs, 'TitleFontSizeMultiplier', 1, 'TitleFontWeight', 'normal');
if ~isempty(ttl), title(ax, ttl); end
end

function export(fig, file)
exportgraphics(fig, file, 'ContentType', 'vector', 'BackgroundColor', 'white');
end
