function ex3_cria_simulink(modelo)
% EX3_CRIA_SIMULINK  Cria o diagrama Simulink da malha do exercício 3 (slide 18).
%
%   Ref -> Nref -> (+/-) -> PID -> Atuador (Ka) -> Saturação (±Usat) -> Planta -> y
%                    ^-------------- Calibração <-- Sensor <---------------------|
%
% Todos os blocos usam variáveis (Kp, Ki, Kd, Nf, Nref, Kcal, Kg, zeta, wn,
% Ks, tau, Ka, Usat, ref_t, ref_y, Tsim), definidas por ex3_projeto_controle.m.
% Para usar o modelo manualmente, rode o script uma vez: ao final ele deixa
% no workspace todas as variáveis, com os ganhos do PID do item c2, e o
% modelo pode ser simulado pelo botão Run.

if nargin < 1, modelo = 'ex3_malha_controle'; end

if bdIsLoaded(modelo), close_system(modelo, 0); end
if isfile([modelo '.slx']), delete([modelo '.slx']); end
new_system(modelo);
set_param(modelo, 'StopTime', 'Tsim', 'Solver', 'ode45', ...
          'MaxStep', '1e-4', 'RelTol', '1e-5');

b = @(nome) [modelo '/' nome];

% ---- Caminho direto ----
add_block('simulink/Sources/Repeating Sequence', b('Referencia'), ...
          'rep_seq_t', 'ref_t', 'rep_seq_y', 'ref_y', 'Position', [20 95 70 135]);
add_block('simulink/Math Operations/Gain', b('Nref'), ...
          'Gain', 'Nref', 'Position', [110 100 150 130]);
add_block('simulink/Math Operations/Sum', b('Erro'), ...
          'Inputs', '|+-', 'IconShape', 'round', 'ShowName', 'off', ...
          'Position', [190 105 210 125]);
add_block('simulink/Continuous/PID Controller', b('Controlador'), ...
          'P', 'Kp', 'I', 'Ki', 'D', 'Kd', 'N', 'Nf', ...
          'LimitOutput', 'on', ...                  % mesma saturação do atuador,
          'UpperSaturationLimit', 'Usat/Ka', ...    % referida à saída do PID,
          'LowerSaturationLimit', '-Usat/Ka', ...   % para o anti-windup
          'AntiWindupMode', 'clamping', ...
          'Position', [250 95 330 135]);
add_block('simulink/Math Operations/Gain', b('Atuador'), ...
          'Gain', 'Ka', 'Position', [370 100 420 130]);
add_block('simulink/Discontinuities/Saturation', b('Saturacao'), ...
          'UpperLimit', 'Usat', 'LowerLimit', '-Usat', 'Position', [460 100 500 130]);
add_block('simulink/Continuous/Transfer Fcn', b('Planta'), ...
          'Numerator', 'Kg*wn^2', 'Denominator', '[1 2*zeta*wn wn^2]', ...
          'Position', [540 95 640 135]);

% ---- Realimentação ----
add_block('simulink/Continuous/Transfer Fcn', b('Sensor'), ...
          'Numerator', 'Ks', 'Denominator', '[tau 1]', 'Orientation', 'left', ...
          'Position', [540 200 620 240]);
add_block('simulink/Math Operations/Gain', b('Calibracao'), ...
          'Gain', 'Kcal', 'Orientation', 'left', 'Position', [380 205 430 235]);

% ---- Visualização e registro ----
add_block('simulink/Signal Routing/Mux', b('Mux'), 'Inputs', '2', ...
          'Position', [700 30 705 70]);
add_block('simulink/Sinks/Scope', b('Ref x Saida'), 'Position', [740 35 770 65]);
ws = {'r', 'Referencia', [110 20 170 40]
      'U', 'Saturacao',  [540 20 600 40]
      'y', 'Planta',     [700 105 760 125]
      'ym','Calibracao', [250 260 310 280]};
for k = 1:size(ws, 1)
    add_block('simulink/Sinks/To Workspace', b(['ws_' ws{k,1}]), ...
              'VariableName', ws{k,1}, 'SaveFormat', 'Timeseries', ...
              'Position', ws{k,3});
end

% ---- Ligações ----
lig = {'Referencia/1', 'Nref/1'
       'Nref/1',       'Erro/1'
       'Erro/1',       'Controlador/1'
       'Controlador/1','Atuador/1'
       'Atuador/1',    'Saturacao/1'
       'Saturacao/1',  'Planta/1'
       'Planta/1',     'Sensor/1'
       'Sensor/1',     'Calibracao/1'
       'Calibracao/1', 'Erro/2'
       'Referencia/1', 'Mux/1'
       'Planta/1',     'Mux/2'
       'Mux/1',        'Ref x Saida/1'
       'Referencia/1', 'ws_r/1'
       'Saturacao/1',  'ws_U/1'
       'Planta/1',     'ws_y/1'
       'Calibracao/1', 'ws_ym/1'};
for k = 1:size(lig, 1)
    add_line(modelo, lig{k,1}, lig{k,2}, 'autorouting', 'smart');
end

save_system(modelo);
end
