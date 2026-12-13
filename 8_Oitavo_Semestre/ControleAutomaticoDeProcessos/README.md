# ControleAutomaticoDeProcessos

Total de arquivos de programacao neste ramo: 17

## Subpastas

- Atividade 1: 6 arquivo(s) de programacao (condicionamento de sinais, ADC e PWM no STM32F411, com relatorio)
- Exercicios: 8 arquivo(s) de programacao (acoes de controle, PID e Ziegler-Nichols)
- P1: 0 arquivo(s) de programacao (resumo e revisao)
- P2: 2 arquivo(s) de programacao (revisao e simulacao)
- Slides de aula: 0 arquivo(s) de programacao

O projeto final da disciplina (Conversor Buck com controle digital) fica em repositorio proprio: https://github.com/PedroI1S/ConversorBuck

## O que cada codigo faz

- ca07_slide10.m: simulacao de controle em tempo discreto por equacoes de diferencas.

### Atividade 1

- firmware/src/main.c: aquisicao por ADC e geracao de PWM de 20 kHz no STM32F411.
- matlab/etapa1_projeto.m: projeto do circuito de condicionamento de sinais.
- matlab/etapa1_modelo.m: constroi o modelo Simulink/Simscape da etapa.
- matlab/etapa1_simular.m: roda o modelo em cada modo do firmware e plota os sinais.
- matlab/etapa1_figuras_relatorio.m: gera as figuras do relatorio.
- matlab/stm32_adc1_isr.m: rotina de interrupcao do ADC usada dentro do modelo.

### Exercicios

- ex1_acoes_basicas.m: respostas das acoes ON/OFF, P, I e D.
- ex2_analise_respostas.m: analise de qual acao ou ganho corrigir em cada resposta.
- ex3_cria_simulink.m: cria o diagrama Simulink da malha do exercicio 3.
- ex3_projeto_controle.m: identificacao dos modelos e projeto da estrutura de controle.
- PID_Digital.m: simulacao de um controlador PID digital.
- Zieglher/zn_curva_reacao.m: metodo da curva de reacao de Ziegler-Nichols.
- Zieglher/zn_cria_controladores.m: cria as malhas P, PI, PD e PID no Simulink.
- Zieglher/zn_parcelas_pid.m: mostra as parcelas P, I e D de uma malha.

### P2

- q4_simulacao_pid_pwm_adc.m: simulacao de controle digital PID com PWM e ADC.
- figuras/gera_figuras_revisao.m: gera as figuras da revisao.
