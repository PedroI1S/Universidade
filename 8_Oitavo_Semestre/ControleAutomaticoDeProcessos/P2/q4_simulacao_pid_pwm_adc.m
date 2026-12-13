%% Q4 (P2 antiga) - Controle digital PID + PWM + ADC com superdiscretizacao
% Estrutura no padrao dos slides CA08 (slides 8, 9 e 15) e CA10 (slide 8).
% Blocos que valem nota na prova: Referencia, Discretizacao, Controle, PWM+ADC.
%
% OBS: o enunciado diz "planta conforme questao 3 com L=2mH", que e ambiguo
% nesta versao da prova. Aqui uso G(s)=3/(s+1) da questao 2 e sensor ideal.
% Para trocar, mude so G e H na secao "Discretizacao".
clear; clc; close all

%% ---------------- Parametros ----------------
Ts   = 1/10e3;          % amostragem do ADC / controle: 10 kHz -> 100 us
tPWM = 100e-9;          % resolucao do PWM: 100 ns
P    = round(Ts/tPWM);  % subdivisoes por periodo = 1000 (superdiscretizacao)
Tsc  = Ts/P;            % passo da planta "pseudocontinua" = 100 ns
E    = 30;              % fonte do PWM [V]
nAD  = 10; Q = 2^nAD;   % ADC 10 bits -> 1024 niveis
EAD  = 3;               % faixa de entrada do ADC: 0-3 V
Kcc  = EAD/E;           % ganho do condicionamento (3/30 = 0.1, igual ao slide 15)
Ttot = 0.3;             % tempo de simulacao
N    = round(Ttot/Ts);  % 3000 amostras de controle

%% ---------------- Discretizacao (c2d + tfdata) ----------------
s  = tf('s');
G  = 3/(s+1);                 % planta
H  = tf(1);                   % sensor (ideal). Ex.: H=(s+1)/(s^2+5*s+6)
Gd = c2d(G, Tsc, 'zoh');      % planta discretizada com Tsc (Obs.1 do slide 16)
Hd = c2d(H, Tsc, 'zoh');      % sensor discretizado com Tsc
[ng, dg] = tfdata(Gd, 'v');   % coeficientes para a equacao de diferencas
[nh, dh] = tfdata(Hd, 'v');
Hdc = dcgain(H);              % ganho DC do sensor (para "desfazer" na medida)

%% ---------------- Controle: PID continuo -> discreto (CA10 slide 7) ------
Kp = 0.5; Ki = 320; Kd = 0.002;   % ganhos de tempo continuo (forma paralela)
KI = Ki*Ts;                        % = K*T/Ti
KP = Kp - KI/2;                    % = K - K*T/(2Ti)  (trapezoidal)
KD = Kd/Ts;                        % = K*Td/T
Usat = E;                          % saturacao da acao de controle (fonte)

%% ---------------- Vetores ----------------
o   = 3;                           % offset de indice (permite k-1, k-2)
ref = zeros(1,N+o); e  = zeros(1,N+o); u  = zeros(1,N+o);
uP  = zeros(1,N+o); uI = zeros(1,N+o); uD = zeros(1,N+o);
d   = zeros(1,N+o); ym = zeros(1,N+o); ymQ = zeros(1,N+o);
pwm = zeros(1,(N+o)*P); y = zeros(1,(N+o)*P); ys = zeros(1,(N+o)*P);
t   = ((1:N+o)-o)*Ts;

for k = o:N+o-1
    %% ---- Referencia periodica (30 ms) ----
    tm = mod(t(k), 30e-3);                 % tempo dentro do periodo
    if tm < 10e-3
        ref(k) = 8;
    elseif tm < 25e-3
        ref(k) = 20;
    else
        ref(k) = 20 - 12*(tm-25e-3)/5e-3;  % rampa 20 -> 8 em 5 ms
    end

    %% ---- PID digital (equacoes de diferencas) ----
    e(k)  = ref(k) - ym(k);
    uP(k) = KP*e(k);
    uI(k) = uI(k-1) + KI*e(k);
    uD(k) = KD*(e(k) - e(k-1));
    u(k)  = uP(k) + uI(k) + uD(k);
    u(k)  = min(max(u(k), 0), Usat);       % saturacao (PWM unipolar 0..E)
    if u(k) == 0 || u(k) == Usat           % anti-windup simples
        uI(k) = uI(k-1);
    end

    %% ---- ZOH -> PWM: mesma energia u(k)*Ts = d(k)*E ----
    d(k) = round(u(k)*P/E);                % razao ciclica em "contagens" (0..P)

    %% ---- Laco superdiscretizado (P iteracoes por amostra k) ----
    for cc = 1:P
        kc = k*P + cc;
        if cc <= d(k), pwm(kc) = E; else, pwm(kc) = 0; end    % comparador
        % planta (1a ordem): y(kc) = -a1*y(kc-1) + b0*pwm(kc) + b1*pwm(kc-1)
        y(kc)  = (-dg(2:end)*y(kc-1:-1:kc-numel(dg)+1)' + ...
                   ng*pwm(kc:-1:kc-numel(ng)+1)') / dg(1);
        % sensor + condicionamento (ganho Kcc)
        ys(kc) = (-dh(2:end)*ys(kc-1:-1:kc-numel(dh)+1)' + ...
                   nh*(Kcc*y(kc:-1:kc-numel(nh)+1))') / dh(1);
    end

    %% ---- ADC: amostragem + retencao + quantizacao (CA08 slide 15) ----
    vAD      = min(max(ys(kc), 0), EAD);   % entrada limitada a 0-3 V
    ymQ(k)   = round(vAD*Q/EAD);           % codigo digital 0..1023 (Q-1 na pratica)
    ym(k+1)  = (ymQ(k)/Q*EAD)/(Kcc*Hdc);   % volta para a unidade da saida
end

%% ---------------- Graficos: erro e amostra digital da saida -------------
idx = o:N+o-1;
figure('Position',[100 100 900 600])
subplot(2,1,1)
stairs(t(idx)*1e3, ref(idx), 'LineWidth',1.2); hold on
stairs(t(idx)*1e3, ym(idx+1), 'LineWidth',1.2); grid on
ylabel('Saida'); legend('ref(k)','y_m(k) (ADC)')
title('Referencia e amostra digital da saida')
subplot(2,1,2)
stairs(t(idx)*1e3, e(idx), 'LineWidth',1.2); grid on
xlabel('t (ms)'); ylabel('e(k)'); title('Erro')
