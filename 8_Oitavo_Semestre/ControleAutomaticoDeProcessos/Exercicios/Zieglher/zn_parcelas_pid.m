function zn_parcelas_pid(tipo, modelo)
%ZN_PARCELAS_PID  Mostra as parcelas P, I e D de uma das malhas ZN.
%
%   zn_parcelas_pid            % malha ZN_PID
%   zn_parcelas_pid('PI')      % malha ZN_PI ('P', 'PI', 'PD' ou 'PID')
%
% Separa a ação de controle nas três parcelas dos ramos paralelos do bloco:
%   u_P(t) = KP*e(t)
%   u_I(t) = KI*int e(t) dt
%   u_D(t) = KD*derivada filtrada de e(t)   (filtro N do bloco)
% e plota as três junto com o total, como nos slides.
%
% Nada é alterado no modelo: o erro é reconstruído a partir da referência e
% da saída (e = r - ym, com ym = saída passada pelo sensor), e os ganhos são
% lidos do próprio bloco PID. No fim o script confere o resultado
% resimulando a planta com o u calculado e comparando com a saída do modelo.

if nargin < 1, tipo = 'PID'; end
if nargin < 2, modelo = 'ControleZieglher'; end

load_system(modelo);
pre = ['ZN_' tipo '_'];

%% Bloco PID da malha escolhida e seus ganhos
% (o bloco PID é um link de biblioteca, então o BlockType dele é 'Reference';
%  por isso a busca é pelo nome, que começa com ZN_<tipo>)
pids = find_system(modelo, 'SearchDepth', 1, 'Type', 'block');
nomes = get_param(pids, 'Name');
if ischar(nomes), nomes = {nomes}; end
k = find(startsWith(nomes, ['ZN_' tipo ' ']) | strcmp(nomes, ['ZN_' tipo]), 1);
if isempty(k)
    error('Não achei o bloco PID da malha ZN_%s em %s.', tipo, modelo);
end
bloco = pids{k};

% slResolve avalia o campo mesmo quando ele é uma expressão (ex.: 0.6*ku)
KP = slResolve(get_param(bloco, 'P'), bloco);
KI = slResolve(get_param(bloco, 'I'), bloco);
KD = slResolve(get_param(bloco, 'D'), bloco);
N  = slResolve(get_param(bloco, 'N'), bloco);
forma = get_param(bloco, 'Form');
if ~strcmp(get_param(bloco, 'Controller'), 'PID')   % P, PI e PD zeram parcelas
    if ~contains(get_param(bloco, 'Controller'), 'I'), KI = 0; end
    if ~contains(get_param(bloco, 'Controller'), 'D'), KD = 0; end
end
if strcmp(forma, 'Ideal')      % forma ideal: P*(1 + I/s + D*s) -> converte
    KI = KP*KI;  KD = KP*KD;
end
fprintf('%s\n  Form=%s | KP=%.5g KI=%.5g KD=%.5g N=%g\n', bloco, forma, KP, KI, KD, N);
if KI > 0, fprintf('  Ti = KP/KI = %.4g s\n', KP/KI); end
if KD > 0, fprintf('  Td = KD/KP = %.4g s\n', KD/KP); end

%% Simulação e sinais da malha
porta = str2double(get_param([modelo '/' pre 'Saida'], 'Port'));
out = sim(modelo, 'MaxStep', '1e-3', 'RelTol', '1e-8', 'SaveOutput', 'on', ...
          'OutputSaveName', 'yout', 'SaveFormat', 'Dataset', ...
          'ReturnWorkspaceOutputs', 'on');
sinal = out.yout{porta}.Values;
t = sinal.Time;  y = squeeze(sinal.Data);

% o solver é de passo variável; lsim e a integral pedem tempo uniforme
dt = min(1e-3, (t(end) - t(1))/5000);
tu = (t(1):dt:t(end))';
y  = interp1(t, y, tu);  t = tu;

% referência (bloco Step da malha)
bs = [modelo '/' pre 'Degrau'];
t0 = slResolve(get_param(bs, 'Time'), bs);
r0 = slResolve(get_param(bs, 'Before'), bs);
r1 = slResolve(get_param(bs, 'After'), bs);
r = r0 + (r1 - r0)*(t >= t0);

% erro visto pelo controlador: e = r - ym, com ym = y filtrado pelo sensor
bsen = [modelo '/' pre 'Sensor'];
H = tf(slResolve(get_param(bsen, 'Numerator'), bsen), ...
       slResolve(get_param(bsen, 'Denominator'), bsen));
ym = lsim(H, y, t);
e  = r - ym;

%% Parcelas
s = tf('s');
uP = KP*e;
uI = KI*cumtrapz(t, e);
if KD > 0, uD = lsim(KD*N*s/(s + N), e, t); else, uD = zeros(size(t)); end
u  = uP + uI + uD;

%% Conferência: resimula a planta com o u calculado
ba = [modelo '/' pre 'Atuador'];  bp = [modelo '/' pre 'Planta'];
Ka = slResolve(get_param(ba, 'Gain'), ba);
Gp = tf(slResolve(get_param(bp, 'Numerator'), bp), ...
        slResolve(get_param(bp, 'Denominator'), bp));
y_ref = lsim(Ka*Gp, u, t);
fprintf('  conferência: y recalculado bate com o do modelo (erro máx. = %.3f%% da amplitude)\n', ...
        100*max(abs(y - y_ref))/max(abs(y)));

%% Gráficos
figure('Name', ['Parcelas ' tipo], 'Color', 'w', 'Position', [100 100 900 640]);
if exist('theme', 'file'), theme(gcf, 'light'); end
subplot(3,1,1);
plot(t, r, '--', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.2); hold on;
plot(t, y, 'k', 'LineWidth', 1.8);
grid on; ylabel('r, y'); legend('Referência', 'Saída y', 'Location', 'southeast');
title(sprintf('Malha ZN\\_%s: K_P=%.4g  K_I=%.4g  K_D=%.4g', tipo, KP, KI, KD));

subplot(3,1,2);
plot(t, e, 'Color', [0.85 0.33 0.1], 'LineWidth', 1.8);
grid on; ylabel('erro e(t)'); yline(0, 'k-');

subplot(3,1,3);
plot(t, uP, 'LineWidth', 1.6); hold on;
plot(t, uI, 'LineWidth', 1.6);
plot(t, uD, 'LineWidth', 1.6);
plot(t, u, 'k', 'LineWidth', 2);
grid on; ylabel('ação de controle'); xlabel('t (s)'); yline(0, 'k-');
legend('u_P = K_P e', 'u_I = K_I \int e', 'u_D = K_D de/dt (filtrada)', ...
       'u = u_P + u_I + u_D', 'Location', 'northeast');
% o "chute" da derivada no degrau é muito maior que o resto: limita a escala
% para as três parcelas ficarem visíveis e anota o pico que ficou de fora
lim = 1.2*max([abs(uP); abs(uI); 1e-3]);
if max(abs(uD)) > lim
    ylim([-lim lim]);
    text(0.02, 0.92, sprintf('pico de u_D no degrau = %.2f (fora da escala)', max(abs(uD))), ...
         'Units', 'normalized', 'Color', [0.64 0.08 0.18]);
end

if ~isfolder('figuras'), mkdir('figuras'); end
exportgraphics(gcf, fullfile('figuras', ['zn_parcelas_' tipo '.png']), 'Resolution', 150);
end
