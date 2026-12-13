function ccr1 = stm32_adc1_isr(adc_dr, arr, modo)
%#codegen
% ADC1 end-of-conversion ISR of the STM32F411 firmware (Etapa 1).
%
% This is the body of the "Firmware: ISR do ADC1" MATLAB Function block in
% Etapa1_Condicionamento.slx (etapa1_modelo copies it into the block).
%
% Runs once per PWM period (20 kHz): TIM1's update event (TRGO) starts an
% ADC1 conversion, and when it ends this routine computes the next duty
% cycle. It only uses integer arithmetic with C semantics (truncating
% division), so it ports line by line to
%
%   void ADC_IRQHandler(void)            (firmware/src/main.c)
%
% Inputs:  adc_dr  ADC1->JDR1, 12-bit conversion result (0..4095)
%          arr     TIM1->ARR, counter peak in center-aligned mode (2500)
%          modo    1 = Atividade 2: duty cycle follows the ADC sample
%                  2 = Atividade 3: sine generated in the MCU
%                  3 = Atividade 3: trapezoid generated in the MCU
% Output:  ccr1    value written to TIM1->CCR1. The register is preloaded,
%                  so it only takes effect at the next update event.

N        = uint32(400);    % samples per reference cycle: 20 kHz / 400 = 50 Hz
VREF_MIN = uint32(620);    % 0.5 V in ADC codes (keeps the duty cycle away from 0 and 100 %)
VREF_MAX = uint32(3102);   % 2.5 V

persistent k sine_table
if isempty(k)
    k = uint32(0);
    % const uint16_t sine_table[N] in the C firmware
    mid = double(VREF_MIN + VREF_MAX)/2;
    amp = double(VREF_MAX - VREF_MIN)/2;
    sine_table = uint16(round(mid + amp*sin(2*pi*(0:399)/400)));
end

if modo == 2
    vref = uint32(sine_table(k + 1));
elseif modo == 3
    vref = trapezoid(k, N, VREF_MIN, VREF_MAX);
else
    vref = uint32(adc_dr);
end

% K_PWM = ARR/4095 maps the 12-bit value onto the timer range
ccr1 = uint16(idivide(vref*uint32(arr), uint32(4095)));

% Reference sample counter: restart at the end of each cycle (k == N)
k = k + 1;
if k == N
    k = uint32(0);
end
end

function v = trapezoid(k, N, vmin, vmax)
% Four equal stages: rising ramp, high level, falling ramp, low level
q = idivide(N, uint32(4));
if k < q
    v = vmin + idivide((vmax - vmin)*k, q);
elseif k < 2*q
    v = vmax;
elseif k < 3*q
    v = vmax - idivide((vmax - vmin)*(k - 2*q), q);
else
    v = vmin;
end
end
