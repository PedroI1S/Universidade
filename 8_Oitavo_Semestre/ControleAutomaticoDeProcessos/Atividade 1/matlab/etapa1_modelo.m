function etapa1_modelo
% Builds Etapa1_Condicionamento.slx, the Simulink/Simscape model of Etapa 1:
%
%   function generator -> divider -> [subtractor + offset -> Sallen-Key] -> ADC
%   STM32F411 (ADC1 + firmware ISR + TIM1 PWM) -> RC-RC filter -> oscilloscope
%
% Runs etapa1_projeto first and stores its parameters (prm) in the model
% workspace, so the .slx is self-contained. Run this again after changing
% the design: it rebuilds the model and refreshes the component labels.
% Manual edits to the .slx are lost when it is rebuilt.

here = fileparts(mfilename('fullpath'));
run(fullfile(here, 'etapa1_projeto.m'));
S   = load(fullfile(here, 'etapa1_params.mat'));
prm = S.prm;

mdl = 'Etapa1_Condicionamento';
if bdIsLoaded(mdl), close_system(mdl, 0); end
new_system(mdl);
load_system({'fl_lib', 'ee_lib', 'nesl_utility'});

mws = get_param(mdl, 'ModelWorkspace');
mws.DataSource = 'Model File';
assignin(mws, 'prm', prm);

set_param(mdl, 'StopTime', num2str(3/prm.gen.f), 'SolverType', 'Variable-step', ...
    'Solver', 'daessc', 'MaxStep', '1e-6', 'RelTol', '1e-4', ...
    'SignalLogging', 'on', 'SignalLoggingName', 'logsout', ...
    'ReturnWorkspaceOutputs', 'on');

nl   = newline;
RES  = 'fl_lib/Electrical/Electrical Elements/Resistor';
CAP  = 'fl_lib/Electrical/Electrical Elements/Capacitor';
GND  = 'fl_lib/Electrical/Electrical Elements/Electrical Reference';
OA   = 'ee_lib/Integrated Circuits/Band-Limited Op-Amp';
CVS  = ['fl_lib/Electrical/Electrical Sources/Controlled Voltage' nl 'Source'];
DCV  = 'fl_lib/Electrical/Electrical Sources/DC Voltage Source';
VS   = 'fl_lib/Electrical/Electrical Sensors/Voltage Sensor';
S2P  = ['nesl_utility/Simulink-PS' nl 'Converter'];
P2S  = ['nesl_utility/PS-Simulink' nl 'Converter'];
SOL  = ['nesl_utility/Solver' nl 'Configuration'];
GOTO = 'simulink/Signal Routing/Goto';
FROM = 'simulink/Signal Routing/From';
HIDE = {'ShowName', 'off'};

% Port conventions (checked against the Simscape sources):
%   R, C, DC source: L1 = +, R1 = -        op-amp: L1 = +, L2 = -, R1 = out
%   controlled source: L1 = +, R1 = input, R2 = -
%   voltage sensor:    L1 = +, R1 = V output, R2 = -

%% Function generator and point 1 (signal to be measured)
gen  = add(mdl, 'simulink/Sources/Repeating Sequence', 'Gerador de sinais', [30 285 80 315], ...
    'rep_seq_t', '[0 1/(2*prm.gen.f) 1/prm.gen.f]', 'rep_seq_y', '[0 prm.gen.Vmax 0]');
anno(mdl, sprintf('Triangular %g Hz, 0–%g V', prm.gen.f, prm.gen.Vmax), [25 255]);
gs2p = add(mdl, S2P, 'S2P gerador', [110 290 140 310], 'Unit', 'V', HIDE{:});
gcvs = add(mdl, CVS, 'Fonte do gerador', [180 210 220 270], HIDE{:});
g0   = add(mdl, GND, 'GND0', [200 300 220 320], HIDE{:});
sol1 = add(mdl, SOL, 'Solver 1', [100 345 150 375], 'DoDC', 'on', HIDE{:});  % start from DC steady state
vs1  = add(mdl, VS, 'Sensor 1', [260 180 300 240], 'Orientation', 'right', HIDE{:});
gs1  = add(mdl, GND, 'GNDS1', [315 255 335 275], HIDE{:});
p2s1 = add(mdl, P2S, 'P2S 1', [325 185 355 205], 'Unit', 'V', HIDE{:});
gt1  = add(mdl, GOTO, 'Goto 1', [405 185 445 205], 'GotoTag', 'v1', HIDE{:});
anno(mdl, '(1) sinal medido', [255 155]);

wire(mdl, out(gen), in(gs2p));
wire(mdl, R(gs2p), R(gcvs));
wire(mdl, R(gcvs, 2), L(g0));
wire(mdl, R(sol1), L(g0));
wire(mdl, L(vs1), L(gcvs));
wire(mdl, R(vs1, 2), L(gs1));
wire(mdl, R(vs1), L(p2s1));
logged(wire(mdl, out(p2s1), in(gt1)), 'v_medido');

%% Transducer: resistive divider R1/R2
r1 = add(mdl, RES, 'R1', [480 150 500 200], 'Orientation', 'down', ...
    'R', 'prm.div.R1', 'R_unit', 'Ohm', 'AttributesFormatString', eng(prm.div.R1, 'Ω'));
r2 = add(mdl, RES, 'R2', [480 240 500 290], 'Orientation', 'down', ...
    'R', 'prm.div.R2', 'R_unit', 'Ohm', 'AttributesFormatString', eng(prm.div.R2, 'Ω'));
g2 = add(mdl, GND, 'GND2', [480 330 500 350], HIDE{:});
anno(mdl, 'Vin2', [530 200]);
anno(mdl, 'Vin1', [530 290]);
wire(mdl, L(gcvs), L(r1));
wire(mdl, R(r1), L(r2));
wire(mdl, R(r2), L(g2));

%% Subtractor + offset (op-amp 1): Vo = Voffset + Vin2 - Vin1
% Not built in Etapa 1 (prm.spec.subtrator = false): the divider tap feeds
% the ADC pin directly. src is the node that drives point 2.
if ~prm.spec.subtrator
    src = R(r1);
else
    ra  = add(mdl, RES, 'Ra', [600 210 650 230], 'R', 'prm.sub.Ra', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sub.Ra, 'Ω'), 'NamePlacement', 'alternate');
    ri  = add(mdl, RES, 'Ri', [600 240 650 260], 'R', 'prm.sub.Ri', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sub.Ri, 'Ω'));
    oa1 = add(mdl, OA, 'U1', [760 205 800 265], opamp_params());
    rf  = add(mdl, RES, 'Rf', [760 295 810 315], 'R', 'prm.sub.Rf', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sub.Rf, 'Ω'));
    vcc = add(mdl, DCV, '3,3 V', [590 60 630 120], 'v0', 'prm.spec.Vcc', 'v0_unit', 'V');
    gv  = add(mdl, GND, 'GNDV', [600 140 620 160], HIDE{:});
    rx  = add(mdl, RES, 'Rx', [650 30 700 50], 'R', 'prm.sub.Rx', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sub.Rx, 'Ω'));
    ry  = add(mdl, RES, 'Ry', [770 70 790 120], 'Orientation', 'down', 'R', 'prm.sub.Ry', ...
        'R_unit', 'Ohm', 'AttributesFormatString', eng(prm.sub.Ry, 'Ω'));
    gy  = add(mdl, GND, 'GNDY', [770 140 790 160], HIDE{:});
    rb  = add(mdl, RES, 'Rb', [694 130 714 180], 'Orientation', 'down', 'R', 'prm.sub.Rb', ...
        'R_unit', 'Ohm', 'AttributesFormatString', eng(prm.sub.Rb, 'Ω'));
    anno(mdl, sprintf('Voffset ≈ %.2f V', prm.sub.Voff_th), [712 14]);

    wire(mdl, R(r1), L(ra));               % Vin2
    wire(mdl, R(r2), L(ri));               % Vin1
    wire(mdl, R(ra), L(oa1, 1));
    wire(mdl, R(ri), L(oa1, 2));
    wire(mdl, L(oa1, 2), L(rf));
    wire(mdl, R(rf), R(oa1));
    wire(mdl, L(vcc), L(rx));
    wire(mdl, R(vcc), L(gv));
    wire(mdl, R(rx), L(ry));
    wire(mdl, R(ry), L(gy));
    wire(mdl, R(rx), L(rb));
    wire(mdl, R(rb), L(oa1, 1));
    src = R(oa1);
end

%% Point 2 (ADC input), after the Sallen-Key low-pass when it is built
vs2  = add(mdl, VS, 'Sensor 2', [1160 220 1200 280], 'Orientation', 'right', HIDE{:});
gs2  = add(mdl, GND, 'GNDS2', [1210 295 1230 315], HIDE{:});
p2s2 = add(mdl, P2S, 'P2S 2', [1225 225 1255 245], 'Unit', 'V', HIDE{:});
gt2  = add(mdl, GOTO, 'Goto 2', [1310 225 1350 245], 'GotoTag', 'v2', HIDE{:});
anno(mdl, '(2) entrada do ADC', [1155 195]);
wire(mdl, R(vs2, 2), L(gs2));
wire(mdl, R(vs2), L(p2s2));
logged(wire(mdl, out(p2s2), in(gt2)), 'v_adc');

if ~prm.spec.sallen_key
    wire(mdl, src, L(vs2));            % no anti-aliasing filter in Etapa 1
else
    % Sallen-Key low-pass (op-amp 2, unity gain)
    rs1 = add(mdl, RES, 'R5', [880 225 930 245], 'R', 'prm.sk.R1', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sk.R1, 'Ω'));
    rs2 = add(mdl, RES, 'R6', [970 225 1020 245], 'R', 'prm.sk.R2', 'R_unit', 'Ohm', ...
        'AttributesFormatString', eng(prm.sk.R2, 'Ω'));
    cs1 = add(mdl, CAP, 'C1', [940 150 960 200], 'Orientation', 'down', 'c', 'prm.sk.C1', ...
        'c_unit', 'F', 'AttributesFormatString', eng(prm.sk.C1, 'F'));
    cs2 = add(mdl, CAP, 'C2', [1040 260 1060 310], 'Orientation', 'down', 'c', 'prm.sk.C2', ...
        'c_unit', 'F', 'AttributesFormatString', eng(prm.sk.C2, 'F'));
    gc2 = add(mdl, GND, 'GNDC2', [1040 330 1060 350], HIDE{:});
    oa2 = add(mdl, OA, 'U2', [1080 220 1120 280], opamp_params());

    wire(mdl, src, L(rs1));
    wire(mdl, R(rs1), L(rs2));
    wire(mdl, R(rs1), R(cs1));         % C1: node A -> output (feedback)
    wire(mdl, L(cs1), R(oa2));
    wire(mdl, R(rs2), L(cs2));
    wire(mdl, R(cs2), L(gc2));
    wire(mdl, R(rs2), L(oa2, 1));
    wire(mdl, R(oa2), L(oa2, 2));      % follower
    wire(mdl, R(oa2), L(vs2));
end

%% Microcontroller: firmware mode selector and STM32F411 subsystem
fr2  = add(mdl, FROM, 'From ADC', [600 467 640 487], 'GotoTag', 'v2', HIDE{:});
modo = add(mdl, 'simulink/Sources/Constant', 'Modo do firmware', [600 520 640 550], 'Value', '1');
anno(mdl, sprintf('1 = ADC → PWM (Atividade 2)\n2 = senoide (Atividade 3)\n3 = trapézio (Atividade 3)'), ...
    [565 570]);
mcu = build_mcu(mdl, [700 450 840 560]);
gt3 = add(mdl, GOTO, 'Goto 3', [880 560 920 580], 'GotoTag', 'v3', HIDE{:});
anno(mdl, '(3) PWM (0–3,3 V)', [850 470]);
wire(mdl, out(fr2), in(mcu, 1));
wire(mdl, out(modo), in(mcu, 2));

%% Output filter R4/C4 -> R3/C3 and point 4
os2p = add(mdl, S2P, 'S2P PWM', [880 495 910 515], 'Unit', 'V', HIDE{:});
ocvs = add(mdl, CVS, 'Pino PA8', [940 490 980 550], 'Orientation', 'left');
go   = add(mdl, GND, 'GNDO', [915 575 935 595], HIDE{:});
sol2 = add(mdl, SOL, 'Solver 2', [840 610 890 640], HIDE{:});
r4   = add(mdl, RES, 'R4', [1010 510 1060 530], 'R', 'prm.filt.R4', 'R_unit', 'Ohm', ...
    'AttributesFormatString', eng(prm.filt.R4, 'Ω'));
c4   = add(mdl, CAP, 'C4', [1080 550 1100 600], 'Orientation', 'down', 'c', 'prm.filt.C4', ...
    'c_unit', 'F', 'AttributesFormatString', eng(prm.filt.C4, 'F'));
g4   = add(mdl, GND, 'GND4', [1080 620 1100 640], HIDE{:});
r3   = add(mdl, RES, 'R3', [1110 510 1160 530], 'R', 'prm.filt.R3', 'R_unit', 'Ohm', ...
    'AttributesFormatString', eng(prm.filt.R3, 'Ω'));
c3   = add(mdl, CAP, 'C3', [1180 550 1200 600], 'Orientation', 'down', 'c', 'prm.filt.C3', ...
    'c_unit', 'F', 'AttributesFormatString', eng(prm.filt.C3, 'F'));
g3   = add(mdl, GND, 'GND3', [1180 620 1200 640], HIDE{:});
vs4  = add(mdl, VS, 'Sensor 4', [1230 490 1270 550], 'Orientation', 'right', HIDE{:});
gs4  = add(mdl, GND, 'GNDS4', [1280 570 1300 590], HIDE{:});
p2s4 = add(mdl, P2S, 'P2S 4', [1295 495 1325 515], 'Unit', 'V', HIDE{:});
gt4  = add(mdl, GOTO, 'Goto 4', [1375 495 1415 515], 'GotoTag', 'v4', HIDE{:});
anno(mdl, '(4) saída filtrada', [1225 465]);

logged(wire(mdl, out(mcu, 1), in(os2p)), 'pwm');
wire(mdl, out(mcu, 1), in(gt3));
wire(mdl, R(os2p), R(ocvs));
wire(mdl, R(ocvs, 2), L(go));
wire(mdl, R(sol2), L(go));
wire(mdl, L(ocvs), L(r4));
wire(mdl, R(r4), L(c4));
wire(mdl, R(c4), L(g4));
wire(mdl, R(r4), L(r3));
wire(mdl, R(r3), L(c3));
wire(mdl, R(c3), L(g3));
wire(mdl, R(r3), L(vs4));
wire(mdl, R(vs4, 2), L(gs4));
wire(mdl, R(vs4), L(p2s4));
logged(wire(mdl, out(p2s4), in(gt4)), 'v_saida');

%% Oscilloscope
tags  = {'v1', 'v2', 'v3', 'v4'};
names = {'(1) sinal medido', '(2) entrada do ADC', '(3) PWM', '(4) saída filtrada'};
scope = add(mdl, 'simulink/Sinks/Scope', 'Osciloscópio', [1560 150 1610 310], 'NumInputPorts', '4');
for i = 1:4
    y  = 160 + 40*(i - 1);
    fb = add(mdl, FROM, ['From ' tags{i}], [1420 y 1460 y + 20], 'GotoTag', tags{i}, HIDE{:});
    set_param(wire(mdl, out(fb), in(scope, i)), 'Name', names{i});
end
cfg = get_param(scope, 'ScopeConfiguration');
cfg.LayoutDimensions = [4 1];

%% Area boxes like the block diagram on slide 5
box_area(mdl, 'Gerador de funções', [15 110 455 400]);
box_area(mdl, 'Transdutor', [460 110 560 370]);
if prm.spec.subtrator
    box_area(mdl, 'Subtrator + offset (U1)', [570 0 850 370]);
end
if prm.spec.sallen_key
    box_area(mdl, 'Filtro Sallen-Key (U2)', [860 110 1140 370]);
end
box_area(mdl, 'Microcontrolador', [550 420 860 660]);
box_area(mdl, 'Filtro passa-baixas de saída', [870 440 1430 660]);
box_area(mdl, 'Osciloscópio (telas do slide 5)', [1390 110 1640 340]);

save_system(mdl, fullfile(here, [mdl '.slx']));

% Diagram images for the report
fig_dir = fullfile(here, 'figuras');
print(['-s' mdl], '-dsvg', fullfile(fig_dir, 'etapa1_modelo.svg'));
print(['-s' mdl '/STM32F411'], '-dsvg', fullfile(fig_dir, 'etapa1_modelo_mcu.svg'));
fprintf('Modelo salvo em %s\n', fullfile(here, [mdl '.slx']));
end

%% MCU subsystem
function h = build_mcu(mdl, pos)
sys = [mdl '/STM32F411'];
h = add_block('simulink/Ports & Subsystems/Subsystem', sys, 'Position', pos);
delete_line(sys, 'In1/1', 'Out1/1');
delete_block([sys '/In1']);
delete_block([sys '/Out1']);
set_param(h, 'AttributesFormatString', 'ADC1 + firmware + TIM1');

ain  = add(sys, 'simulink/Sources/In1', 'PA1 (ADC1_IN1)', [20 103 50 117]);
min_ = add(sys, 'simulink/Sources/In1', 'modo', [20 223 50 237], 'Port', '2');
zoh  = add(sys, 'simulink/Discrete/Zero-Order Hold', 'Amostrador do ADC (TIM1 TRGO)', ...
    [140 95 180 125], 'SampleTime', 'prm.mcu.Ts');
adc  = add(sys, 'simulink/User-Defined Functions/MATLAB Function', 'ADC1 (12 bits)', [270 90 360 130]);
set_script(adc, sprintf([ ...
    'function adc_dr = adc1(v_ain)\n' ...
    '%% STM32F411 ADC1: ideal 12-bit SAR converter, VREF+ = VDDA = 3.3 V.\n' ...
    '%% Sampled once per PWM period by the zero-order hold in front of this block.\n' ...
    'VREF = 3.3;\n' ...
    'adc_dr = uint16(min(max(floor(v_ain/VREF*4096), 0), 4095));\n']));
arr  = add(sys, 'simulink/Sources/Constant', 'TIM1->ARR', [280 165 350 185], ...
    'Value', 'prm.mcu.ARR', 'OutDataTypeStr', 'uint32');
isr  = add(sys, 'simulink/User-Defined Functions/MATLAB Function', 'Firmware: ISR do ADC1', [420 85 550 245]);
set_script(isr, fileread(fullfile(fileparts(mfilename('fullpath')), 'stm32_adc1_isr.m')));
ccr  = add(sys, 'simulink/Discrete/Unit Delay', 'CCR1 (preload: vale no próximo UEV)', ...
    [620 145 660 175], 'SampleTime', 'prm.mcu.Ts');
dtc1 = add(sys, 'simulink/Signal Attributes/Data Type Conversion', 'DTC1', [720 150 760 170], ...
    'OutDataTypeStr', 'double', 'ShowName', 'off');
cnt  = add(sys, 'simulink/Sources/Repeating Sequence', 'TIM1->CNT (up-down, 20 kHz)', [690 250 740 280], ...
    'rep_seq_t', '[0 prm.mcu.Ts/2 prm.mcu.Ts]', 'rep_seq_y', '[0 prm.mcu.ARR 0]');
cmp  = add(sys, 'simulink/Logic and Bit Operations/Relational Operator', 'PWM modo 1: CNT < CCR1', ...
    [820 170 860 210], 'Operator', '<');
dtc2 = add(sys, 'simulink/Signal Attributes/Data Type Conversion', 'DTC2', [910 180 950 200], ...
    'OutDataTypeStr', 'double', 'ShowName', 'off');
gpio = add(sys, 'simulink/Math Operations/Gain', 'GPIO (3,3 V)', [1000 175 1040 205], 'Gain', 'prm.mcu.Vdd');
pwm  = add(sys, 'simulink/Sinks/Out1', 'PA8 (TIM1_CH1)', [1100 183 1130 197]);

wire(sys, out(ain), in(zoh));
wire(sys, out(zoh), in(adc));
logged(wire(sys, out(adc), in(isr, 1)), 'adc_dr');
wire(sys, out(arr), in(isr, 2));
wire(sys, out(min_), in(isr, 3));
logged(wire(sys, out(isr), in(ccr)), 'ccr1');
wire(sys, out(ccr), in(dtc1));
wire(sys, out(cnt), in(cmp, 1));
wire(sys, out(dtc1), in(cmp, 2));
wire(sys, out(cmp), in(dtc2));
wire(sys, out(dtc2), in(gpio));
wire(sys, out(gpio), in(pwm));
end

%% Helpers
function p = opamp_params()
p = {'A', 'prm.oa.A', 'f', 'prm.oa.f', 'f_unit', 'Hz', 'Vdotmax', 'prm.oa.slew', ...
     'Vdotmax_unit', 'V/s', 'Rin', 'prm.oa.Rin', 'Rin_unit', 'Ohm', 'Rout', 'prm.oa.Rout', ...
     'Rout_unit', 'Ohm', 'Vmin', 'prm.oa.Vmin', 'Vmin_unit', 'V', 'Vmax', 'prm.oa.Vmax', 'Vmax_unit', 'V'};
end

function h = add(sys, src, name, pos, varargin)
args = varargin;
if numel(args) == 1 && iscell(args{1}), args = args{1}; end
h = add_block(src, [sys '/' name], 'Position', pos, args{:});
end

function set_script(blk, code)
rt = sfroot;
chart = rt.find('-isa', 'Stateflow.EMChart', 'Path', getfullname(blk));
chart.Script = code;
end

function h = wire(sys, a, b)
h = add_line(sys, a, b, 'autorouting', 'smart');
end

function logged(line, name)
set_param(line, 'Name', name);
set_param(get_param(line, 'SrcPortHandle'), 'DataLogging', 'on');
end

function anno(sys, text, xy)
a = Simulink.Annotation([sys '/' strrep(text, '/', '//')]);
lines = numel(strfind(text, newline)) + 1;
a.Position = [xy, xy + [170 16*lines]];
a.HorizontalAlignment = 'left';
end

function box_area(sys, title, pos)
add_block('built-in/Area', [sys '/' title], 'Position', pos);
end

function p = L(h, i), if nargin < 2, i = 1; end, ph = get_param(h, 'PortHandles'); p = ph.LConn(i); end
function p = R(h, i), if nargin < 2, i = 1; end, ph = get_param(h, 'PortHandles'); p = ph.RConn(i); end
function p = in(h, i), if nargin < 2, i = 1; end, ph = get_param(h, 'PortHandles'); p = ph.Inport(i); end
function p = out(h, i), if nargin < 2, i = 1; end, ph = get_param(h, 'PortHandles'); p = ph.Outport(i); end

function s = eng(x, unit)
prefixes = {'p', 'n', 'µ', 'm', '', 'k', 'M', 'G'};
e = min(max(floor(log10(abs(x))/3), -4), 3);
s = sprintf('%.3g %s%s', x/10^(3*e), prefixes{e + 5}, unit);
end
