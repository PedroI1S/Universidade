%% Cria as malhas P, PI, PD e PID de Ziegler-Nichols no ControleZieglher.slx
% 1) Calcula K, L e T pela curva de reação (Out2) com zn_curva_reacao.
% 2) Calcula os ganhos pela tabela do slide.
% 3) Adiciona ao modelo, abaixo dos blocos existentes, uma malha fechada para
%    cada controlador (Degrau -> Soma -> PID -> Atuador -> Planta -> Sensor),
%    as saídas Out3..Out6 e um Scope comparando as quatro respostas.
%
% Os blocos existentes não são alterados. Todos os blocos novos começam com
% "ZN_"; rodar o script de novo apaga e recria apenas esses blocos. O atuador,
% a planta, o sensor e o degrau são copiados dos blocos Atuador1, Planta1,
% Sensor1 e Step1: se você mudar esses blocos, basta rodar o script de novo.

clear; clc; close all;

modelo = 'ControleZieglher';
dividir_por_K = true;   % regra original de Z-N: KP = (valor da tabela)/K.
                        % Com false usa a tabela do slide sem dividir
                        % (com K = 12.5, P e PI ficam instáveis).
N = 100;                % coeficiente do filtro da derivada (rad/s)

%% Blocos de referência do modelo (ramo da curva de reação)
load_system(modelo);
% (os nomes no modelo têm espaço no início, ex.: ' Planta1')
achar = @(nome) find_system(modelo, 'SearchDepth', 1, 'Regexp', 'on', ...
                            'Name', ['^\s*' nome '$']);
b_step = achar('Step1');   b_step = b_step{1};
b_at   = achar('Atuador1'); b_at  = b_at{1};
b_pl   = achar('Planta1');  b_pl  = b_pl{1};
b_se   = achar('Sensor1');  b_se  = b_se{1};

t_step = str2double(get_param(b_step, 'Time'));
u_step = str2double(get_param(b_step, 'After')) - str2double(get_param(b_step, 'Before'));

%% K, L, T e ganhos
r = zn_curva_reacao(modelo, 2, t_step, u_step);
L = r.L;  T = r.T;
fator = 1;
if dividir_por_K, fator = 1/r.K; end

% {tipo, KP, Ti, Td}
% PD não está na tabela do slide: usa o KP e o Td do PID, sem a integral.
ctrl = {'P',   T/L*fator,     inf,   0
        'PI',  0.9*T/L*fator, 3.3*L, 0
        'PD',  1.2*T/L*fator, inf,   0.5*L
        'PID', 1.2*T/L*fator, 2*L,   0.5*L};

%% Remove o que foi criado em uma execução anterior
velhos = find_system(modelo, 'SearchDepth', 1, 'Regexp', 'on', 'Name', '^ZN_');
for k = 1:numel(velhos)
    lh = get_param(velhos{k}, 'LineHandles');
    for h = [lh.Inport(:); lh.Outport(:)]'
        if h > 0, try, delete_line(h); catch, end, end   % linha já apagada
    end
    delete_block(velhos{k});
end

%% Posição: abaixo de tudo o que já existe
todos = find_system(modelo, 'SearchDepth', 1, 'Type', 'block');
P  = cell2mat(get_param(todos, 'Position'));
x0 = min(P(:,1));
y0 = max(P(:,4)) + 80;
dy = 150;                                   % altura de cada malha

%% Uma malha fechada por controlador
bl = @(nome) [modelo '/' nome];
saidas = cell(1, 4);
for k = 1:4
    tipo = ctrl{k,1};  Kp = ctrl{k,2};  Ti = ctrl{k,3};  Td = ctrl{k,4};
    Ki = Kp/Ti;  Kd = Kp*Td;                % forma paralela do bloco PID
    y  = y0 + (k-1)*dy;
    pre = ['ZN_' tipo '_'];

    add_block('simulink/Sources/Step', bl([pre 'Degrau']), ...
              'Time', get_param(b_step, 'Time'), 'Before', get_param(b_step, 'Before'), ...
              'After', get_param(b_step, 'After'), 'Position', [x0 y x0+30 y+30]);
    add_block('simulink/Math Operations/Sum', bl([pre 'Erro']), ...
              'Inputs', '|+-', 'IconShape', 'round', 'ShowName', 'off', ...
              'Position', [x0+80 y+5 x0+100 y+25]);
    if isinf(Ti), txtTi = 'inf'; else, txtTi = sprintf('%.3g', Ti); end
    nome_c = sprintf('ZN_%s (Kp=%.3g Ti=%s Td=%.3g)', tipo, Kp, txtTi, Td);
    add_block('simulink/Continuous/PID Controller', bl(nome_c), ...
              'Controller', tipo, 'P', sprintf('%.6g', Kp), 'I', sprintf('%.6g', Ki), ...
              'D', sprintf('%.6g', Kd), 'N', sprintf('%g', N), ...
              'Position', [x0+150 y-5 x0+240 y+35]);
    add_block('simulink/Math Operations/Gain', bl([pre 'Atuador']), ...
              'Gain', get_param(b_at, 'Gain'), 'Position', [x0+290 y x0+340 y+30]);
    add_block('simulink/Continuous/Transfer Fcn', bl([pre 'Planta']), ...
              'Numerator', get_param(b_pl, 'Numerator'), ...
              'Denominator', get_param(b_pl, 'Denominator'), ...
              'Position', [x0+390 y-5 x0+490 y+35]);
    add_block('simulink/Continuous/Transfer Fcn', bl([pre 'Sensor']), ...
              'Numerator', get_param(b_se, 'Numerator'), ...
              'Denominator', get_param(b_se, 'Denominator'), 'Orientation', 'left', ...
              'Position', [x0+390 y+60 x0+490 y+100]);
    add_block('simulink/Sinks/Out1', bl([pre 'Saida']), ...
              'Position', [x0+600 y+8 x0+630 y+22]);

    liga(modelo, [pre 'Degrau'], 1, [pre 'Erro'], 1);
    liga(modelo, [pre 'Erro'],   1, nome_c, 1);
    liga(modelo, nome_c,         1, [pre 'Atuador'], 1);
    liga(modelo, [pre 'Atuador'],1, [pre 'Planta'], 1);
    liga(modelo, [pre 'Planta'], 1, [pre 'Saida'], 1);
    liga(modelo, [pre 'Planta'], 1, [pre 'Sensor'], 1);
    liga(modelo, [pre 'Sensor'], 1, [pre 'Erro'], 2);
    saidas{k} = [pre 'Planta'];
end

%% Scope comparando referência e as quatro saídas
ym = y0 + 1.5*dy;
add_block('simulink/Signal Routing/Mux', bl('ZN_Mux'), 'Inputs', '5', ...
          'Position', [x0+760 ym-80 x0+765 ym+80]);
add_block('simulink/Sinks/Scope', bl('ZN_Comparacao'), ...   % entradas: ref, P, PI, PD, PID
          'Position', [x0+830 ym-15 x0+860 ym+15]);
liga(modelo, 'ZN_P_Degrau', 1, 'ZN_Mux', 1);
for k = 1:4
    liga(modelo, saidas{k}, 1, 'ZN_Mux', k+1);
end
liga(modelo, 'ZN_Mux', 1, 'ZN_Comparacao', 1);

save_system(modelo);
fprintf('\nMalhas P, PI, PD e PID criadas em %s.slx (saídas Out3 a Out6).\n\n', modelo);

%% Simula e compara
% O PI demora ~16 s para acomodar, então a comparação roda por 25 s
% (só nesta simulação; o StopTime salvo no modelo não muda).
t_sim = 25;
out = sim(modelo, 'StopTime', num2str(t_sim), 'SaveOutput', 'on', ...
          'OutputSaveName', 'yout', 'SaveFormat', 'Dataset', ...
          'ReturnWorkspaceOutputs', 'on');
ref = u_step;
figure('Name', 'Z-N: P, PI, PD, PID', 'Color', 'w', 'Position', [100 100 850 480]);
if exist('theme', 'file'), theme(gcf, 'light'); end
cores = lines(4);
fprintf('%-4s %8s %8s %8s %8s %10s %10s\n', 'Tipo', 'KP', 'KI', 'KD', ...
        'Mp(%)', 'y final', 'ts 2% (s)');
for k = 1:4
    s_ = out.yout{2 + k}.Values;             % Out3..Out6
    t = s_.Time;  y = squeeze(s_.Data);
    plot(t, y, 'LineWidth', 1.8, 'Color', cores(k,:)); hold on;
    Kp = ctrl{k,2};
    % Valor final teórico: com integral vai à referência; sem integral
    % (P, PD) sobra erro: y = ref*Kp*K/(1 + Kp*K)
    if isinf(ctrl{k,3}), yf = ref*Kp*r.K/(1 + Kp*r.K); else, yf = ref; end
    Mp = max(0, (max(y) - yf)/yf*100);       % sobressinal sobre o valor final
    fora = find(abs(y - yf) > 0.02*abs(yf), 1, 'last');
    if isempty(fora), ts = 0;
    elseif fora == numel(t), ts = NaN;     % não acomodou dentro da simulação
    else, ts = t(fora) - t_step; end
    fprintf('%-4s %8.4f %8.4f %8.4f %8.1f %10.3f %10.2f\n', ctrl{k,1}, Kp, ...
            Kp/ctrl{k,3}, Kp*ctrl{k,4}, Mp, yf, ts);
end
plot([0 t_step t_step t(end)], [0 0 ref ref], 'k--');
grid on; xlabel('t (s)'); ylabel('y'); xlim([0 t_sim]);
legend([ctrl(:,1)' {'Referência'}], 'Location', 'southeast');
title('Ziegler-Nichols (curva de reação): P, PI, PD e PID');

if ~isfolder('figuras'), mkdir('figuras'); end
exportgraphics(gcf, fullfile('figuras', 'zn_comparacao.png'), 'Resolution', 150);

%% Função local
function liga(modelo, b1, p1, b2, p2)
% Liga a saída p1 do bloco b1 à entrada p2 do bloco b2 (pelos handles das
% portas, para aceitar nomes com espaços e parênteses).
h1 = get_param([modelo '/' b1], 'PortHandles');
h2 = get_param([modelo '/' b2], 'PortHandles');
add_line(modelo, h1.Outport(p1), h2.Inport(p2), 'autorouting', 'smart');
end
