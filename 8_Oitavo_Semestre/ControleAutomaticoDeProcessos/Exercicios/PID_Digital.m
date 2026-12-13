%% Simulacao de um controlador PID digital
clear; close all; clc;

%% Especificacao do sistema
Vcc = 24;
amplitude = 6;                 % V (12 Vpp)
offset = 12;                   % V
period = 20e-3;                % s
simulation_time = 0.5;         % s
simulation_step = 200e-6;      % passo dos graficos (deve ser << period/2)

% O ADC e o controlador trabalham no periodo de amostragem especificado.
Ts = 200e-6;                   % s
adc_bits = 10;
adc_min = 0;
adc_max = 3;
pwm_bits = 8;
pid_limit = 0.98 * Vcc;

%% Ganhos do PID
% Estes ganhos sao um ponto de partida e podem ser ajustados na simulacao.
Kp = 0.30;
Ki = 800;
Kd = 0.0001;

%% Modelos continuos (entrada e saida em volts)
% Planta: 4e6 / (s^2 + 3200s + 4e6)
Ap = [0 1; -4e6 -3200];
Bp = [0; 4e6];
Cp = [1 0];
Dp = 0;

% Sensor: 16e6 / (s^2 + 2000s + 16e6)
As = [0 1; -16e6 -2000];
Bs = [0; 16e6];
Cs = [1 0];
Ds = 0;

% Discretizacao exata por exponencial de matriz, sem depender do
% Control System Toolbox.
[Adp, Bdp] = discretize_system(Ap, Bp, Ts);
[Ads, Bds] = discretize_system(As, Bs, Ts);

%% Inicializacao
t = (0:Ts:simulation_time).';
n = numel(t);

x_plant = zeros(2, 1);
x_sensor = zeros(2, 1);
reference = offset + amplitude * ones(size(t));
reference(mod(t, period) >= period/2) = offset - amplitude;

y = zeros(n, 1);
y_sensor = zeros(n, 1);
y_measured = zeros(n, 1);
control = zeros(n, 1);
pwm_command = zeros(n, 1);
adc_code = zeros(n, 1);

e_previous = 0;
e_previous2 = 0;
u_previous = 0;

% O condicionamento do sensor converte 0--24 V em 0--3 V para o ADC.
sensor_scale = adc_max / Vcc;
adc_levels = 2^adc_bits - 1;
pwm_levels = 2^pwm_bits - 1;

%% Simulacao
for k = 1:n
    % Saida da planta e ruido de medicao (desvio padrao de 2% da saida).
    y(k) = Cp*x_plant + Dp*control(max(k-1, 1));

    % Sensor e conversao A/D.
    y_sensor(k) = Cs*x_sensor + Ds*y(k);
    noise = 0.02 * abs(y_sensor(k)) * randn;
    adc_input = min(max(sensor_scale*(y_sensor(k) + noise), ...
        adc_min), adc_max);
    adc_code(k) = round((adc_input-adc_min)/(adc_max-adc_min)*adc_levels);
    adc_input_quantized = adc_code(k)/adc_levels*(adc_max-adc_min) + adc_min;
    y_measured(k) = adc_input_quantized/sensor_scale;

    % PID incremental (equacao de diferencas).
    error = reference(k) - y_measured(k);
    delta_u = Kp*(error-e_previous) ...
        + Ki*Ts*error ...
        + (Kd/Ts)*(error-2*e_previous+e_previous2);
    u_unlimited = u_previous + delta_u;
    u = min(max(u_unlimited, 0), pid_limit);

    % Anti-windup simples: nao integra contra uma saturacao ativa.
    if (u ~= u_unlimited) && sign(error) == sign(u_unlimited-u)
        u = u_previous + Kp*(error-e_previous) ...
            + (Kd/Ts)*(error-2*e_previous+e_previous2);
        u = min(max(u, 0), pid_limit);
    end

    % PWM de 8 bits e reconstrucao da tensao aplicada ao atuador.
    pwm_command(k) = round(u/pid_limit*pwm_levels);
    control(k) = pwm_command(k)/pwm_levels*pid_limit;

    e_previous2 = e_previous;
    e_previous = error;
    u_previous = control(k);

    % Atualizacao dos estados para o proximo periodo de amostragem.
    x_plant = Adp*x_plant + Bdp*control(k);
    x_sensor = Ads*x_sensor + Bds*y(k);
end

%% Graficos
plot_step = max(1, round(simulation_step/Ts));
indices = 1:plot_step:n;

figure('Name', 'PID digital');
subplot(3, 1, 1);
plot(t(indices), reference(indices), '--', t(indices), y(indices), 'LineWidth', 1.1);
grid on;
ylabel('Tensao (V)');
legend('Referencia', 'Saida', 'Location', 'best');
title('Resposta do sistema');

subplot(3, 1, 2);
plot(t(indices), y_measured(indices), 'LineWidth', 1.1);
grid on;
ylabel('Medicao (V)');
title('Medicao apos ruido e ADC');

subplot(3, 1, 3);
stairs(t(indices), control(indices), 'LineWidth', 1.1);
grid on;
xlabel('Tempo (s)');
ylabel('PWM (V)');
title('Sinal aplicado ao atuador');

%% Funcao local: discretizacao exata de um sistema de estados
function [Ad, Bd] = discretize_system(A, B, Ts)
    n_states = size(A, 1);
    augmented = expm([A, B; zeros(1, n_states+1)]*Ts);
    Ad = augmented(1:n_states, 1:n_states);
    Bd = augmented(1:n_states, n_states+1);
end
