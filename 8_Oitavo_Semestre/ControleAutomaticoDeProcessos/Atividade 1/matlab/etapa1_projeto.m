%% Etapa 1 — Projeto do circuito de condicionamento de sinais
% Conversor Buck com controle digital — UTFPR, Projeto de Controle Automático
%
% Designs the signal-conditioning chain of P-A1 (slides 4 and 5), picks
% commercial component values, checks the result analytically and saves
% everything the Simulink/Simscape model needs in etapa1_params.mat.
%
%   Vin ─► divider ─► [subtractor + offset ─► Sallen-Key LPF] ─► ADC
%          R1, R2      op-amp 1               op-amp 2
%
% Etapa 1 only builds the divider and the output filter (slide 5): the
% subtractor, the offset and the Sallen-Key are designed here for the next
% stages, but spec.subtrator = spec.sallen_key = false leaves them out of
% the chain, so the divider tap (0–2 V) goes straight to the ADC pin.
%
%   PWM pin (0–3.3 V) ─► R4/C4 ─► R3/C3 ─► oscilloscope      (output filter)
%
% Resistors are E96 (1 %), capacitors E12 (5 %, C0G or film).
% When built, the op-amps run from a single 3.3 V supply and are
% rail-to-rail (e.g. MCP6002), so the ADC input can never leave 0–3.3 V.

here = fileparts(mfilename('fullpath'));

%% Requirements (slides 4 and 5)
spec.Vin_fs      = 10;      % [V]   full-scale input: lab test, 0–10 V triangle (slide 5)
spec.Vin_fs_buck = 30;      % [V]   full-scale input on the buck output (slide 4)
spec.Vdiv_fs     = 2;       % [V]   divider output at full scale
spec.Zin_min     = 38e3;    % [Ohm] subtractor minimum input impedance
spec.Voffset     = 0.5;     % [V]   offset -> ADC input 0.5–2.5 V
spec.montado     = true;    %       use the values built in the lab (below)
spec.subtrator   = false;   %       subtractor + offset not built in Etapa 1
spec.sallen_key  = false;   %       Sallen-Key not built in Etapa 1
spec.fc_sk       = 1e3;     % [Hz]  Sallen-Key natural frequency, 1/(2*pi*sqrt(R1R2C1C2))
spec.zeta_sk     = 0.4;     %       Sallen-Key damping ratio
spec.fc_out      = 1e3;     % [Hz]  cutoff of each RC section of the output filter
spec.Vcc         = 3.3;     % [V]   op-amp supply, offset reference and ADC VREF+

% Test signal from the function generator (slide 5)
gen.f    = 60;              % [Hz]
gen.Vmax = spec.Vin_fs;     % [V]   triangle from 0 V to Vmax (10 Vpp, 5 V offset)

% STM32F411CE (Black Pill): TIM1 center-aligned at 20 kHz, ADC1 triggered by TIM1 TRGO
mcu.f_clk = 100e6;                              % [Hz]  SYSCLK = APB2 = TIM1 clock
mcu.f_pwm = 20e3;                               % [Hz]
mcu.ARR   = round(mcu.f_clk/(2*mcu.f_pwm));     % up-down counter peak (2500)
mcu.Ts    = 1/mcu.f_pwm;                        % [s]  one ADC sample per PWM period
mcu.bits  = 12;
mcu.Vref  = spec.Vcc;                           % [V]  VREF+ = VDDA
mcu.Vdd   = spec.Vcc;                           % [V]  GPIO high level

% Op-amp model (MCP6002-like): open-loop gain, GBW, slew rate, rails
oa.A    = 1e5;
oa.GBW  = 1e6;              % [Hz]
oa.f    = oa.GBW/oa.A;      % [Hz]  open-loop -3 dB frequency
oa.slew = 0.6e6;            % [V/s]
oa.Rin  = 1e9;              % [Ohm]
oa.Rout = 100;              % [Ohm]
oa.Vmin = 0;                % [V]
oa.Vmax = spec.Vcc;         % [V]

%% 1) Transducer: resistive divider
div      = design_divider(spec.Vin_fs, spec.Vdiv_fs);
div_buck = design_divider(spec.Vin_fs_buck, spec.Vdiv_fs);

% As built in the lab, with the parts on hand (390 Ω, 1, 1.5 and 10 kΩ;
% 100 nF): R1 = 10 kΩ, R2 = 1.5 kΩ + 1 kΩ, so k = 0.2 exactly (0–2 V)
div_proj = div;
if spec.montado
    div = make_divider(spec.Vin_fs, 10e3, 1.5e3 + 1e3);
end

%% 2) Subtractor with offset (one op-amp: Vo = Voffset + Vin2 - Vin1)
% Ri = Rf = R sets the input impedance of the Vin1 input, so R >= 38 kOhm
% (2 % margin for the resistor tolerance). On the non-inverting side the
% divider and the offset network have their own Thevenin resistances, so
% Ra and Rb are reduced by those amounts to keep Ra_eff = Rb_eff = R.
sub.R  = e96_up(1.02*spec.Zin_min);
sub.Ri = sub.R;
sub.Rf = sub.R;
sub.Ra = e96(sub.R - div.Rth);

% Offset reference: Rx/Ry divider from the 3.3 V rail (slide 4, right)
sub.Ry      = 10e3;
sub.Rx      = e96(sub.Ry*(spec.Vcc/spec.Voffset - 1));
sub.Voff_th = spec.Vcc*sub.Ry/(sub.Rx + sub.Ry);
sub.Rth_off = par(sub.Rx, sub.Ry);
sub.Rb      = e96(sub.R - sub.Rth_off);

% Exact DC transfer with the chosen values (Sallen-Key has unity DC gain)
if spec.subtrator
    Ra_eff = sub.Ra + div.Rth;
    Rb_eff = sub.Rb + sub.Rth_off;
    G      = 1 + sub.Rf/sub.Ri;
    chain.gain   = G*div.k*Rb_eff/(Ra_eff + Rb_eff);      % V at the ADC per V at the input
    chain.offset = G*sub.Voff_th*Ra_eff/(Ra_eff + Rb_eff);% V at the ADC for 0 V input
    chain.Zin1   = sub.Ri;                                % seen by Vin1
    chain.Zin2   = sub.Ra + Rb_eff;                       % seen by Vin2
    chain.Voff_alvo = spec.Voffset;
else
    chain.gain   = div.k;                                 % divider tap straight to PA1
    chain.offset = 0;
    chain.Zin1   = 0;                                     % Vin1 is the generator ground
    chain.Zin2   = div.R1 + div.R2;                       % load on the generator
    chain.Voff_alvo = 0;
end

%% 3) Sallen-Key low-pass, unity gain
% H(s) = 1 / (R1 R2 C1 C2 s^2 + C2 (R1 + R2) s + 1),  C1 = feedback capacitor
% A real (R1, R2) pair exists only if C2/C1 <= zeta^2, so search every E12
% capacitor pair that satisfies it and keep the one closest to the target.
E12  = [1 1.2 1.5 1.8 2.2 2.7 3.3 3.9 4.7 5.6 6.8 8.2];
Cset = reshape(E12'*10.^(-9:-7), 1, []);                  % 1 nF ... 820 nF
w0   = 2*pi*spec.fc_sk;
z    = spec.zeta_sk;
sk.err = inf;
for C1 = Cset
    for C2 = Cset(Cset <= z^2*C1*(1 + 1e-9))
        s    = 2*z/(w0*C2);             % R1 + R2
        p    = 1/(w0^2*C1*C2);          % R1 * R2
        disc = max(s^2 - 4*p, 0);
        R    = e96([s + sqrt(disc), s - sqrt(disc)]/2);
        if any(R < 1e3 | R > 100e3), continue, end
        f0   = 1/(2*pi*sqrt(R(1)*R(2)*C1*C2));
        zeta = (R(1) + R(2))/2*sqrt(C2/(R(1)*R(2)*C1));
        err  = abs(f0/spec.fc_sk - 1) + abs(zeta/z - 1);
        if err < sk.err
            sk = struct('R1', R(1), 'R2', R(2), 'C1', C1, 'C2', C2, ...
                        'f0', f0, 'zeta', zeta, 'err', err);
        end
    end
end

%% 4) Output filter: passive RC-RC (slide 5)
% Each section has fc = 1/(2*pi*R*C) = 1 kHz; the second one has 10x the
% impedance so it barely loads the first.
filt.C4 = 100e-9;
filt.R4 = e96(1/(2*pi*spec.fc_out*filt.C4));
filt.R3 = 10*filt.R4;
filt.C3 = filt.C4/10;

% As built with 100 nF capacitors only: two equal 1.5 kΩ/100 nF sections
% (1.06 kHz each); the second loads the first, so the overall -3 dB point
% drops to about 400 Hz
filt_proj = filt;
if spec.montado
    filt.R4 = 1.5e3;
    filt.R3 = 1.5e3;
    filt.C3 = 100e-9;
end

%% Transfer functions and figures of merit
H_sk_alvo = tf(w0^2, [1 2*z*w0 w0^2]);
H_sk      = tf(1, [sk.R1*sk.R2*sk.C1*sk.C2, sk.C2*(sk.R1 + sk.R2), 1]);
H_filt    = tf(1, [filt.R4*filt.C4*filt.R3*filt.C3, ...
                   filt.R4*filt.C4 + filt.R3*filt.C3 + filt.R4*filt.C3, 1]);

gain_at  = @(H, f) abs(squeeze(freqresp(H, 2*pi*f)));
delay_at = @(H, f) -angle(squeeze(freqresp(H, 2*pi*f)))/(2*pi*f);

sk.f3dB     = bandwidth(H_sk)/(2*pi);
sk.att_nyq  = 20*log10(gain_at(H_sk, mcu.f_pwm/2));
sk.att_fs   = 20*log10(gain_at(H_sk, mcu.f_pwm));
sk.delay60  = delay_at(H_sk, gen.f);

filt.f3dB    = bandwidth(H_filt)/(2*pi);
filt.att_pwm = 20*log10(gain_at(H_filt, mcu.f_pwm));
filt.ripple  = 2*mcu.Vdd/pi*gain_at(H_filt, mcu.f_pwm);  % fundamental peak, D = 50 %
filt.delay60 = delay_at(H_filt, gen.f);

adc.lsb      = mcu.Vref/2^mcu.bits;
adc.code_min = floor(chain.offset/adc.lsb);
adc.code_max = floor((chain.offset + chain.gain*spec.Vin_fs)/adc.lsb);
adc.levels   = adc.code_max - adc.code_min + 1;
adc.res_in   = adc.lsb/chain.gain;                              % input volts per LSB
adc.res_buck = adc.lsb/(chain.gain*div_buck.k/div.k);           % same, 0–30 V divider

%% Report
fprintf('\n=== Etapa 1: componentes (E96 1 %%, capacitores E12) ===\n');
fprintf('Transdutor (0–%g V -> 0–%g V): R1 = %s, R2 = %s  (P_R1 = %.0f mW)\n', ...
    spec.Vin_fs, spec.Vdiv_fs, eng(div_proj.R1, 'Ω'), eng(div_proj.R2, 'Ω'), 1e3*div_proj.P_R1);
if spec.montado
    fprintf('  montado no laboratório   : R1 = %s, R2 = %s -> 0–%.3f V\n', ...
        eng(div.R1, 'Ω'), eng(div.R2, 'Ω'), div.k*spec.Vin_fs);
end
fprintf('  divisor do buck (0–%g V)  : R1 = %s, R2 = %s  (P_R1 = %.0f mW)\n', ...
    spec.Vin_fs_buck, eng(div_buck.R1, 'Ω'), eng(div_buck.R2, 'Ω'), 1e3*div_buck.P_R1);
fprintf('Subtrator+offset (não mont.): Ri = Rf = %s, Ra = %s, Rb = %s\n', ...
    eng(sub.R, 'Ω'), eng(sub.Ra, 'Ω'), eng(sub.Rb, 'Ω'));
fprintf('  referência de offset     : Rx = %s (3,3 V), Ry = %s (GND) -> %.4f V\n', ...
    eng(sub.Rx, 'Ω'), eng(sub.Ry, 'Ω'), sub.Voff_th);
fprintf('Sallen-Key (não montado)   : R5 = %s, R6 = %s, C1 = %s (realim.), C2 = %s\n', ...
    eng(sk.R1, 'Ω'), eng(sk.R2, 'Ω'), eng(sk.C1, 'F'), eng(sk.C2, 'F'));
fprintf('Filtro de saída RC-RC      : R4 = %s, C4 = %s, R3 = %s, C3 = %s\n', ...
    eng(filt_proj.R4, 'Ω'), eng(filt_proj.C4, 'F'), eng(filt_proj.R3, 'Ω'), eng(filt_proj.C3, 'F'));
if spec.montado
    fprintf('  montado no laboratório   : R4 = %s, C4 = %s, R3 = %s, C3 = %s\n', ...
        eng(filt.R4, 'Ω'), eng(filt.C4, 'F'), eng(filt.R3, 'Ω'), eng(filt.C3, 'F'));
end

fprintf('\n=== Verificação ===\n');
fprintf('V_adc(0 V)  = %.4f V  (alvo %.2f V)\n', chain.offset, chain.Voff_alvo);
fprintf('V_adc(%g V) = %.4f V  (alvo %.2f V)\n', spec.Vin_fs, ...
    chain.offset + chain.gain*spec.Vin_fs, chain.Voff_alvo + spec.Vdiv_fs);
if spec.subtrator
    fprintf('Impedância de entrada: Vin1 = %s, Vin2 = %s  (mín. %s)\n', ...
        eng(chain.Zin1, 'Ω'), eng(chain.Zin2, 'Ω'), eng(spec.Zin_min, 'Ω'));
else
    fprintf('Carga no gerador: %s; resistência de Thévenin vista pelo ADC: %s\n', ...
        eng(chain.Zin2, 'Ω'), eng(div.Rth, 'Ω'));
end
fprintf('Sallen-Key: f0 = %.1f Hz, ζ = %.3f, f(-3 dB) = %.0f Hz, %.1f dB em %g kHz, %.1f dB em %g kHz\n', ...
    sk.f0, sk.zeta, sk.f3dB, sk.att_nyq, mcu.f_pwm/2e3, sk.att_fs, mcu.f_pwm/1e3);
fprintf('Filtro de saída: f(-3 dB) = %.0f Hz, %.1f dB em %g kHz, ondulação ≈ %.1f mV de pico (D = 50 %%)\n', ...
    filt.f3dB, filt.att_pwm, mcu.f_pwm/1e3, 1e3*filt.ripple);
fprintf('Atraso em %g Hz: Sallen-Key %.0f µs, filtro de saída %.0f µs\n', ...
    gen.f, 1e6*sk.delay60, 1e6*filt.delay60);
fprintf('ADC: códigos %d..%d (%d níveis, %.1f bits), %.1f mV/LSB na entrada (%.1f mV/LSB com o divisor de 30 V)\n', ...
    adc.code_min, adc.code_max, adc.levels, log2(adc.levels), 1e3*adc.res_in, 1e3*adc.res_buck);
fprintf('PWM: ARR = %d -> %.1f bits de resolução na razão cíclica\n\n', mcu.ARR, log2(mcu.ARR));

%% Figures (vector PDF in figuras/ for the report)
fig_dir = fullfile(here, 'figuras');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
f = logspace(1, 5, 2000);

fig1 = figure('Name', 'Sallen-Key');
theme(fig1, 'light');
tl = plot_bode(f, {H_sk_alvo, H_sk}, {'Especificação (f_0 = 1 kHz, \zeta = 0,4)', ...
    sprintf('Componentes E96/E12 (f_0 = %.0f Hz, \\zeta = %s)', sk.f0, strrep(sprintf('%.3f', sk.zeta), '.', ','))}, ...
    [spec.fc_sk, mcu.f_pwm/2], {'f_c', 'f_s/2'});
title(tl, 'Filtro Sallen-Key de 2ª ordem (anti-aliasing)');
exportgraphics(fig1, fullfile(fig_dir, 'etapa1_bode_sallen_key.pdf'), 'ContentType', 'vector');

fig2 = figure('Name', 'Filtro de saída');
theme(fig2, 'light');
tl = plot_bode(f, {H_filt}, {sprintf('RC-RC (f_{-3 dB} = %.0f Hz)', filt.f3dB)}, ...
    [gen.f, mcu.f_pwm], {sprintf('%g Hz', gen.f), 'f_{PWM}'});
title(tl, 'Filtro passa-baixas de saída RC-RC');
exportgraphics(fig2, fullfile(fig_dir, 'etapa1_bode_filtro_saida.pdf'), 'ContentType', 'vector');

fig3 = figure('Name', 'Transferência DC');
theme(fig3, 'light');
vin   = linspace(0, spec.Vin_fs, 200);
v_adc = chain.offset + chain.gain*vin;
yyaxis left
plot(vin, v_adc, 'LineWidth', 1.5); ylabel('Tensão na entrada do ADC (V)');
ylim([0 mcu.Vref]);
yyaxis right
plot(vin, floor(v_adc/adc.lsb), '--', 'LineWidth', 1); ylabel('Código do ADC (12 bits)');
ylim([0 2^mcu.bits - 1]);
grid on; xlabel('Tensão medida (V)');
title('Transferência estática: entrada → ADC');
exportgraphics(fig3, fullfile(fig_dir, 'etapa1_transferencia_dc.pdf'), 'ContentType', 'vector');

%% Save parameters for the model
prm = struct('spec', spec, 'gen', gen, 'mcu', mcu, 'oa', oa, 'div', div, 'div_proj', div_proj, ...
             'div_buck', div_buck, 'sub', sub, 'sk', sk, 'filt', filt, 'filt_proj', filt_proj, ...
             'chain', chain, 'adc', adc);
save(fullfile(here, 'etapa1_params.mat'), 'prm');
fprintf('Parâmetros salvos em %s\n', fullfile(here, 'etapa1_params.mat'));

%% Local functions
function d = design_divider(Vin_fs, Vout_fs)
% R2 = 1 kOhm keeps the Thevenin resistance far below the 38 kOhm load
R2 = 1e3;
d  = make_divider(Vin_fs, e96(R2*(Vin_fs/Vout_fs - 1)), R2);
end

function d = make_divider(Vin_fs, R1, R2)
d.Vin_fs = Vin_fs;
d.R1     = R1;
d.R2     = R2;
d.k      = d.R2/(d.R1 + d.R2);
d.Rth    = par(d.R1, d.R2);
d.P_R1   = (Vin_fs*d.R1/(d.R1 + d.R2))^2/d.R1;
end

function r = par(a, b)
r = a.*b./(a + b);
end

function r = e96(x)
% Nearest E96 value (log distance)
r = x;
for i = 1:numel(x)
    c = e96_decade(x(i));
    [~, j] = min(abs(log(c/x(i))));
    r(i) = c(j);
end
end

function r = e96_up(x)
% Smallest E96 value >= x
c = e96_decade(x);
r = min(c(c >= x*(1 - 1e-12)));
end

function c = e96_decade(v)
% E96 values of the decade containing v, plus the start of the next one
E96 = [100 102 105 107 110 113 115 118 121 124 127 130 133 137 140 143 147 150 ...
       154 158 162 165 169 174 178 182 187 191 196 200 205 210 215 221 226 232 ...
       237 243 249 255 261 267 274 280 287 294 301 309 316 324 332 340 348 357 ...
       365 374 383 392 402 412 422 432 442 453 464 475 487 499 511 523 536 549 ...
       562 576 590 604 619 634 649 665 681 698 715 732 750 768 787 806 825 845 ...
       866 887 909 931 953 976];
c = [E96, 1000]/100*10^floor(log10(v));
end

function s = eng(x, unit)
% 4020 -> '4.02 kΩ'
prefixes = {'p', 'n', 'µ', 'm', '', 'k', 'M', 'G'};
e = min(max(floor(log10(abs(x))/3), -4), 3);
s = sprintf('%.3g %s%s', x/10^(3*e), prefixes{e + 5}, unit);
end

function tl = plot_bode(f, systems, names, marks, mark_names)
tl = tiledlayout(2, 1, 'TileSpacing', 'compact');
ax1 = nexttile(tl); hold(ax1, 'on'); grid(ax1, 'on');
ax2 = nexttile(tl); hold(ax2, 'on'); grid(ax2, 'on');
for i = 1:numel(systems)
    H = squeeze(freqresp(systems{i}, 2*pi*f));
    semilogx(ax1, f, 20*log10(abs(H)), 'LineWidth', 1.4);
    semilogx(ax2, f, unwrap(angle(H))*180/pi, 'LineWidth', 1.4);
end
set([ax1 ax2], 'XScale', 'log');
for i = 1:numel(marks)
    xline(ax1, marks(i), ':', mark_names{i}, 'HandleVisibility', 'off');
    xline(ax2, marks(i), ':', 'HandleVisibility', 'off');
end
ylabel(ax1, 'Magnitude (dB)'); ylabel(ax2, 'Fase (°)'); xlabel(ax2, 'Frequência (Hz)');
legend(ax1, names, 'Location', 'southwest');
linkaxes([ax1 ax2], 'x'); xlim(ax1, [f(1) f(end)]);
end
