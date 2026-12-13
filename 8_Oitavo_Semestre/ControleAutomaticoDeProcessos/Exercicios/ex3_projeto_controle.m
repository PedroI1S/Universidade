%% Exercício 3 (slide 18) - Projeto da estrutura de controle
% Atuador: ganho 100, saturação 200.
% Referência: onda trapezoidal de 100 Vpp (±50 V) e período 1 s.
%
% a) Identificação dos modelos da planta e do sensor + diagrama Simulink
% b) Resposta com ação proporcional de ganho 1 e correção da saída
% c) Inclusão das ações integral e derivativa
%
% Requer: Control System Toolbox e Simulink.
% O diagrama é gerado por ex3_cria_simulink.m (ex3_malha_controle.slx).

clear; clc; close all;
if ~isfolder('figuras'), mkdir('figuras'); end
s = tf('s');

%% ===================== a) IDENTIFICAÇÃO =====================
% ---- Planta: resposta ao degrau de 1.9 (2ª ordem subamortecida) ----
u0_p  = 1.9;      % degrau de entrada
yss_p = 0.7;      % valor final
tp1   = 20e-3;    % instante do 1º pico (s)
tp2   = 60e-3;    % instante do 2º pico (s)
yp1   = 1.38;     % valor do 1º pico (lido no gráfico)
yp2   = 0.99;     % valor do 2º pico (lido no gráfico)

Kg = yss_p/u0_p;                          % ganho estático

% Coeficiente de amortecimento pelo decremento logarítmico entre os picos.
% (O sobressinal do 1º pico, sozinho, daria zeta ~ 0.01, o que não é
%  compatível com o decaimento desenhado; os dois picos são mais confiáveis.)
delta = log((yp1 - yss_p)/(yp2 - yss_p));
zeta  = delta/sqrt(4*pi^2 + delta^2);
Mp    = (yp1 - yss_p)/yss_p;
zeta_Mp = -log(Mp)/sqrt(pi^2 + log(Mp)^2);

Td_osc = tp2 - tp1;                       % período da oscilação amortecida
wd = 2*pi/Td_osc;
wn = wd/sqrt(1 - zeta^2);

Gp = Kg*wn^2/(s^2 + 2*zeta*wn*s + wn^2);

% ---- Sensor: resposta ao degrau de 0.8 (1ª ordem) ----
u0_s  = 0.8;      % degrau de entrada
yss_s = 1.4;      % valor final
t1_s  = 2e-3;     % instante marcado (s)
y1_s  = 1.1;      % saída nesse instante

Ks  = yss_s/u0_s;                         % ganho estático
tau = -t1_s/log(1 - y1_s/yss_s);          % y(t) = yss*(1 - exp(-t/tau))
H   = Ks/(tau*s + 1);

% ---- Atuador e referência ----
Ka    = 100;
Usat  = 200;
ref_t = [0 0.05 0.45 0.55 0.95 1];        % trapézio: rampas de 0.1 s (±50 V)
ref_y = [0 50   50   -50  -50  0];
Tsim  = 2;

fprintf('===== a) Modelos identificados =====\n');
fprintf('Planta: Kg = %.4f | zeta = %.4f (pelo 1º pico seria %.3f) | wn = %.1f rad/s\n', ...
        Kg, zeta, zeta_Mp, wn);
fprintf('        Gp(s) = %.2f / (s^2 + %.2f s + %.1f)\n', Kg*wn^2, 2*zeta*wn, wn^2);
fprintf('Sensor: Ks = %.3f | tau = %.3f ms\n', Ks, tau*1e3);
fprintf('        H(s)  = %.3f / (%.3e s + 1)\n\n', Ks, tau);

% Validação gráfica dos modelos contra os pontos lidos do slide
figura('Ex3 a) Modelos', [80 80 1000 380]);
subplot(1,2,1);
[yg, tg] = step(u0_p*Gp, 0.14);
plot(tg*1e3, yg, 'k', 'LineWidth', 2); hold on;
plot([tp1 tp2]*1e3, [yp1 yp2], 'ro', 'MarkerFaceColor', 'r');
yline(yss_p, ':'); yline(u0_p, '--', 'entrada', 'Color', [0.85 0.33 0.1]);
grid on; xlabel('t (ms)'); title('Planta: modelo x pontos do slide');
legend('Modelo', 'Picos lidos', 'Location', 'southeast');
subplot(1,2,2);
[yh, th] = step(u0_s*H, 12e-3);
plot(th*1e3, yh, 'k', 'LineWidth', 2); hold on;
plot(t1_s*1e3, y1_s, 'ro', 'MarkerFaceColor', 'r');
yline(yss_s, ':'); yline(u0_s, '--', 'entrada', 'Color', [0.85 0.33 0.1]);
grid on; xlabel('t (ms)'); title('Sensor: modelo x ponto do slide');
legend('Modelo', 'Ponto lido', 'Location', 'southeast');
exportgraphics(gcf, fullfile('figuras', 'ex3a_modelos.png'), 'Resolution', 150);

% ---- Diagrama Simulink ----
modelo = 'ex3_malha_controle';
ex3_cria_simulink(modelo);
fprintf('Diagrama Simulink criado: %s.slx\n\n', modelo);

% Parâmetros fixos passados ao modelo em todas as simulações
fixos = struct('Kg', Kg, 'zeta', zeta, 'wn', wn, 'Ks', Ks, 'tau', tau, ...
               'Ka', Ka, 'Usat', Usat, 'ref_t', ref_t, 'ref_y', ref_y, ...
               'Tsim', Tsim, 'Nf', 5000);

%% ===================== b) AÇÃO PROPORCIONAL =====================
fprintf('===== b) Controle proporcional =====\n');

% b1) KP = 1, sem nenhuma correção
c_b1 = struct('Kp', 1, 'Ki', 0, 'Kd', 0, 'Kcal', 1, 'Nref', 1);
L = c_b1.Kp*Ka*Gp*H*c_b1.Kcal;
fprintf('b1) KP = 1: ganho de malha DC = %.1f | polos em MF:\n', dcgain(L));
disp(pole(feedback(L, 1)));
fprintf('    -> Malha INSTÁVEL. Na simulação o atuador satura em ±%d\n', Usat);
fprintf('       e a saída entra em oscilação sustentada (ciclo limite).\n');
r_b1 = simula(modelo, fixos, c_b1);

% b2) Correção 1: compensar o ganho do sensor (Kcal = 1/Ks) para comparar
%     a saída real y com a referência, e reduzir KP até ter margem de ganho.
Kcal = 1/Ks;
m = allmargin(Ka*Gp*H*Kcal);
Kp_crit = min(m.GainMargin);
Kp_b = Kp_crit/3;                          % margem de ganho de ~9.5 dB
Kl = Kp_b*Ka*Kg;                           % ganho de malha DC (com Kcal)
c_b2 = struct('Kp', Kp_b, 'Ki', 0, 'Kd', 0, 'Kcal', Kcal, 'Nref', 1);
fprintf('b2) Com Kcal = 1/Ks: KP crítico = %.4f -> KP = KPcrit/3 = %.4f\n', Kp_crit, Kp_b);
fprintf('    Erro em regime (P): 1/(1+%.3f) = %.1f %%\n', Kl, 100/(1 + Kl));
r_b2 = simula(modelo, fixos, c_b2);

% b3) Correção 2: pré-filtro na referência para anular o erro estático do P
Nref = (1 + Kl)/Kl;
c_b3 = struct('Kp', Kp_b, 'Ki', 0, 'Kd', 0, 'Kcal', Kcal, 'Nref', Nref);
fprintf('b3) Pré-filtro Nref = (1+Kl)/Kl = %.3f -> erro estático nulo (mas depende\n', Nref);
fprintf('    do modelo exato e não rejeita perturbações).\n\n');
r_b3 = simula(modelo, fixos, c_b3);

figura('Ex3 b) Proporcional', [80 80 1000 750]);
plota_caso(3, 1, r_b1, 'b1) K_P = 1 (sem correção): instável, atuador saturado');
plota_caso(3, 2, r_b2, sprintf('b2) K_P = %.4f e K_{cal} = 1/K_s: estável, com erro em regime', Kp_b));
plota_caso(3, 3, r_b3, sprintf('b3) b2 + pré-filtro N_{ref} = %.2f', Nref));
exportgraphics(gcf, fullfile('figuras', 'ex3b_proporcional.png'), 'Resolution', 150);

%% ===================== c) AÇÕES INTEGRAL E DERIVATIVA =====================
fprintf('===== c) Controle PI e PID =====\n');

% c1) PI: a ressonância da planta (zeta ~ 0.13) limita muito o ganho, então o
%     PI fica "dominado pela integral": KP pequeno e KI para ~15 rad/s.
c_c1 = struct('Kp', 0.002, 'Ki', 0.3, 'Kd', 0, 'Kcal', Kcal, 'Nref', 1);

% c2) PID: os zeros do PID são colocados sobre os polos complexos da planta,
%     C(s) = KI*(s^2 + 2*zeta*wn*s + wn^2)/(wn^2*s)
%     => KP = KI*2*zeta/wn, KD = KI/wn^2
%     e a malha fica L(s) ~ Ka*Kg*KI/(s*(tau*s+1)): a derivada "amortece"
%     a ressonância e permite um ganho muito maior.
Ki_pid = 8;
c_c2 = struct('Kp', Ki_pid*2*zeta/wn, 'Ki', Ki_pid, 'Kd', Ki_pid/wn^2, ...
              'Kcal', Kcal, 'Nref', 1);

controles = {c_c1, c_c2};
nomes     = {'PI', 'PID'};
for k = 1:2
    c = controles{k};
    C = pid(c.Kp, c.Ki, c.Kd, 1/fixos.Nf);
    mg = allmargin(C*Ka*Gp*H*Kcal);
    fprintf('%s: KP = %.5f | KI = %.3f | KD = %.3e | MG = %.1f dB | MF = %.1f°\n', ...
            nomes{k}, c.Kp, c.Ki, c.Kd, 20*log10(min(mg.GainMargin)), min(mg.PhaseMargin));
end

% Teste de robustez do PID: planta com os parâmetros do ajuste por mínimos
% quadrados da curva do slide (zeta = 0.121, wn = 153.8 rad/s)
Gp_alt = Kg*153.8^2/(s^2 + 2*0.121*153.8*s + 153.8^2);
C = pid(c_c2.Kp, c_c2.Ki, c_c2.Kd, 1/fixos.Nf);
mg = allmargin(C*Ka*Gp_alt*H*Kcal);
fprintf('PID com planta perturbada: MG = %.1f dB | MF = %.1f° (continua estável)\n\n', ...
        20*log10(min(mg.GainMargin)), min(mg.PhaseMargin));

r_c1 = simula(modelo, fixos, c_c1);
r_c2 = simula(modelo, fixos, c_c2);

figura('Ex3 c) PI e PID', [80 80 1000 520]);
plota_caso(2, 1, r_c1, 'c1) PI (dominado pela integral)');
plota_caso(2, 2, r_c2, 'c2) PID com cancelamento dos polos da planta');
exportgraphics(gcf, fullfile('figuras', 'ex3c_pi_pid.png'), 'Resolution', 150);

%% ===================== Resumo =====================
casos = {'b1 P (KP=1)', r_b1; 'b2 P + Kcal', r_b2; 'b3 P + Kcal + Nref', r_b3; ...
         'c1 PI', r_c1; 'c2 PID', r_c2};
fprintf('%-20s %12s %14s %14s %10s\n', 'Caso', 'Erro RMS (V)', ...
        'Erro t=1.45 s', 'Erro t=1.95 s', 'max|U| (V)');
for k = 1:size(casos, 1)
    r = casos{k,2};
    j = r.t >= 1;                          % 2º período (sem o transitório inicial)
    e = r.r - r.y;
    fprintf('%-20s %12.2f %14.2f %14.2f %10.1f\n', casos{k,1}, sqrt(mean(e(j).^2)), ...
            interp1(r.t, e, 1.45), interp1(r.t, e, 1.95), max(abs(r.U(j))));
end

%% Workspace pronto para rodar o .slx pelo botão Run do Simulink
% As simulações acima passam os ganhos via SimulationInput, que não cria
% variáveis no workspace. Aqui os ganhos do PID (item c2) ficam no workspace;
% altere Kp, Ki, Kd, Nref ou Kcal na Command Window para testar outros casos.
Kp = c_c2.Kp;  Ki = c_c2.Ki;  Kd = c_c2.Kd;
Nf = fixos.Nf; Nref = c_c2.Nref; Kcal = c_c2.Kcal;
fprintf('\nWorkspace com o PID do item c2: o modelo %s.slx pode ser rodado pelo botão Run.\n', modelo);

%% Funções locais
function r = simula(modelo, fixos, c)
% Simula o diagrama Simulink com os parâmetros fixos + ganhos do controlador c.
in = Simulink.SimulationInput(modelo);
p = [fieldnames(fixos) struct2cell(fixos); fieldnames(c) struct2cell(c)];
for k = 1:size(p, 1)
    in = in.setVariable(p{k,1}, p{k,2});
end
out = sim(in);
r.t  = out.y.Time;
r.y  = out.y.Data;
r.r  = interp1(out.r.Time, out.r.Data, r.t);
r.U  = interp1(out.U.Time, out.U.Data, r.t);
r.ym = interp1(out.ym.Time, out.ym.Data, r.t);
end

function figura(nome, pos)
% Figura branca com tema claro (R2025a+ segue o tema do sistema por padrão).
figure('Name', nome, 'Color', 'w', 'Position', pos);
if exist('theme', 'file'), theme(gcf, 'light'); end
end

function plota_caso(n, k, r, titulo)
% Referência x saída (eixo esquerdo) e comando do atuador (eixo direito).
subplot(n, 1, k);
yyaxis left;
plot(r.t, r.r, '--', 'Color', [0.85 0.33 0.1], 'LineWidth', 1.5); hold on;
plot(r.t, r.y, 'k-', 'LineWidth', 1.8);
lim = max(80, 1.1*max(abs(r.y)));
ylabel('r, y (V)'); ylim([-lim lim]);
yyaxis right;
plot(r.t, r.U, '-', 'Color', [0 0.45 0.74 0.35], 'LineWidth', 1);
ylabel('U atuador (V)'); ylim([-250 250]);
ax = gca; ax.YAxis(1).Color = 'k'; ax.YAxis(2).Color = [0 0.45 0.74];
grid on; title(titulo); xlabel('t (s)');
legend('Referência', 'Saída y', 'Atuador U', 'Location', 'eastoutside');
end
