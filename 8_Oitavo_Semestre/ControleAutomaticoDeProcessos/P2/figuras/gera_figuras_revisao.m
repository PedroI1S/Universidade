%% Gera as figuras da revisao da P2 (PDF vetorial em P2/figuras/)
% Rodar a partir da pasta P2:  run figuras/gera_figuras_revisao.m
here = fileparts(mfilename('fullpath'));
p2   = fileparts(here);

%% 0) Simulacao da Q4 (roda primeiro porque o script faz "clear")
run(fullfile(p2,'q4_simulacao_pid_pwm_adc.m')); close all
here = fileparts(which('gera_figuras_revisao')); if isempty(here), here = pwd; end
here = fullfile(fileparts(which('q4_simulacao_pid_pwm_adc')),'figuras');

set(groot,'defaultAxesFontSize',10,'defaultLineLineWidth',1.4, ...
    'defaultAxesTickLabelInterpreter','latex','defaultTextInterpreter','latex', ...
    'defaultLegendInterpreter','latex');
azul = [0 0.32 0.65]; verm = [0.80 0.15 0.10]; cinza = [0.45 0.45 0.45];
salva = @(f,nome) exportgraphics(f, fullfile(here,[nome '.pdf']), 'ContentType','vector');
novafig = @(w,h) iniciaFig(w,h);

%% F7) Resultado da simulacao Q4
f = novafig(16,11);
idx = o:N+o-1;
subplot(3,1,1)
stairs(t(idx)*1e3, ref(idx),'Color',azul); hold on
stairs(t(idx)*1e3, ym(idx+1),'Color',verm); grid on; box on
ylabel('sa\''ida'); legend('$ref(k)$','$y_m(k)$ (ADC)','Location','east')
title('(a) Refer\^encia e amostra digital da sa\''ida')
subplot(3,1,2)
stairs(t(idx)*1e3, e(idx),'Color',azul); grid on; box on
ylabel('$e(k)$'); title('(b) Erro')
subplot(3,1,3)
k0 = find(d>100 & d<900, 1); if isempty(k0), k0 = o+200; end
kcz = (k0*P+1):((k0+3)*P);           % 3 periodos de PWM
plot((kcz-(o*P))*Tsc*1e3, pwm(kcz),'Color',azul); grid on; box on
ylim([-3 33]); xlabel('$t$ (ms)'); ylabel('PWM (V)')
title(sprintf('(c) Zoom: 3 per\\''iodos de PWM ($T_s$ = 0,1 ms, $P$ = 1000, $d$ = %d, %d, %d)',d(k0),d(k0+1),d(k0+2)))
salva(f,'f7_q4_simulacao')

%% F1) Referencia da Q4
f = novafig(16,5.5);
tt = 0:1e-5:0.09; r = zeros(size(tt));
for i = 1:numel(tt)
    tm = mod(tt(i),30e-3);
    if tm < 10e-3, r(i) = 8; elseif tm < 25e-3, r(i) = 20; else, r(i) = 20-12*(tm-25e-3)/5e-3; end
end
plot(tt*1e3, r,'Color',azul); hold on; grid on; box on
xline([10 25 30 40 55 60 70 85],':','Color',cinza,'LineWidth',0.8);
xticks(0:5:90); yticks([0 8 20]); ylim([0 25.5]); xlim([0 90])
xlabel('$t$ (ms)'); ylabel('$ref(t)$')
text(17.5,18.3,'20','HorizontalAlignment','center')
text(5,9.7,'8','HorizontalAlignment','center')
text(31.5,15,'rampa','HorizontalAlignment','left')
text(35,9.7,'8','HorizontalAlignment','center')
plot([10 40],[22.6 22.6],'-','Color',cinza,'LineWidth',0.8); plot([10 40],[22.6 22.6],'|','Color',cinza,'MarkerSize',6)
text(25,23.6,'per\''iodo = 30 ms','HorizontalAlignment','center','FontSize',9)
salva(f,'f1_referencia_q4')

%% F2) Onda quadrada X(z) = Z{6 + 12*sum (-1)^k u(n-50k)}
f = novafig(16,4.8);
n = 0:249; x = 6 + 12*(mod(floor(n/50),2)==0);
stem(n,x,'filled','MarkerSize',2.5,'Color',azul,'LineWidth',0.6); grid on; box on
ylim([0 21]); yticks([0 6 18]); xticks(0:50:250)
xlabel('$n$ (amostras)'); ylabel('$x[n]$')
salva(f,'f2_onda_quadrada')

%% F3) ZOH x PWM (mesma area por periodo)
f = novafig(16,8);
u = [12 18 9 21 15]; Ts1 = 1; E1 = 24;
subplot(2,1,1); hold on
for k = 1:numel(u)
    fill([k-1 k k k-1], [0 0 u(k) u(k)], azul, 'FaceAlpha',0.25,'EdgeColor',azul,'LineWidth',1.2);
    text(k-0.5, u(k)/2, sprintf('$u(%d)T_s$',k-1),'HorizontalAlignment','center','FontSize',9)
end
xlim([0 5]); ylim([0 27]); yline(E1,'--','Color',cinza,'LineWidth',0.8);
ylabel('ZOH'); title('ZOH: largura fixa $T_s$, amplitude $u(k)$ vari\''avel'); grid on; box on
set(gca,'XTick',0:5,'XTickLabel',{'0','$T_s$','$2T_s$','$3T_s$','$4T_s$','$5T_s$'})
subplot(2,1,2); hold on
for k = 1:numel(u)
    d = u(k)*Ts1/E1;
    fill([k-1 k-1+d k-1+d k-1], [0 0 E1 E1], verm, 'FaceAlpha',0.25,'EdgeColor',verm,'LineWidth',1.2);
    text(k-1+d/2, E1+2.3, sprintf('$d(%d)$',k-1),'HorizontalAlignment','center','FontSize',9)
end
xlim([0 5]); ylim([0 30]); ylabel('PWM'); grid on; box on
title('PWM: amplitude fixa $E$, largura $d(k) = u(k)\,T_s/E$ vari\''avel')
set(gca,'XTick',0:5,'XTickLabel',{'0','$T_s$','$2T_s$','$3T_s$','$4T_s$','$5T_s$'})
salva(f,'f3_zoh_pwm')

%% F4) Q1: max|z| em funcao de L + polos
f = novafig(16,6);
Lv = linspace(-0.003,0.005,800); mz = arrayfun(@(L) max(abs(roots([1 0.2 250*L 0.3]))), Lv);
subplot(1,2,1)
plot(Lv*1e3, mz,'Color',azul); hold on; grid on; box on
yline(1,'--','Color',verm); xline([-2 3.88],':','Color',cinza,'LineWidth',1)
patch([0 3.88 3.88 0],[0.6 0.6 1 1],[0.2 0.7 0.3],'FaceAlpha',0.15,'EdgeColor','none')
xlabel('$L$ (mH)'); ylabel('$\max|z_i|$'); ylim([0.6 1.2])
title('Est\''avel onde $\max|z_i| < 1$')
text(1.9,1.12,'$0 < L < 3{,}88$ mH','HorizontalAlignment','center')
subplot(1,2,2)
th = linspace(0,2*pi,300); plot(cos(th),sin(th),'k','LineWidth',0.8); hold on
Ls = [1 2 3.88 4.5]*1e-3; cor = [azul; [0.2 0.6 0.2]; [0.9 0.6 0]; verm]; h = gobjects(1,4);
for i = 1:4
    pz = roots([1 0.2 250*Ls(i) 0.3]);
    h(i) = plot(real(pz),imag(pz),'x','Color',cor(i,:),'MarkerSize',9,'LineWidth',1.8);
end
axis equal; xlim([-1.3 1.3]); ylim([-1.3 1.3]); grid on; box on
xlabel('Re'); ylabel('Im'); title('Polos para alguns $L$')
legend(h,{'1 mH','2 mH','3,88 mH','4,5 mH'},'Location','eastoutside','FontSize',8)
salva(f,'f4_q1_jury')

%% F5) Q2: max|polo| em funcao de K
f = novafig(16,5.5);
Kv = linspace(-1,16,1500); a = exp(-0.2); b = exp(-0.3); g = 3*(a-b);
mz = arrayfun(@(K) max([abs(roots([1 (g*K-(a+b)) a*b])); exp(-0.1)]), Kv);
plot(Kv, mz,'Color',azul); hold on; grid on; box on
yline(1,'--','Color',verm); xline([-0.201 13.55],':','Color',cinza,'LineWidth',1)
patch([-0.201 13.55 13.55 -0.201],[0.7 0.7 1 1],[0.2 0.7 0.3],'FaceAlpha',0.15,'EdgeColor','none')
xlabel('$K$'); ylabel('$\max|z_i|$'); ylim([0.7 1.4])
text(6.7,0.76,'$-0{,}201 < K < 13{,}55$','HorizontalAlignment','center')
salva(f,'f5_q2_ganho')

%% F6) Q3: polos de G(z) (Forward, T = 0,5) no plano z
f = novafig(9,8.5);
pz = roots([1 -2.5 2.5 -1]);
th = linspace(0,2*pi,300); hold on
fill(cos(th),sin(th),[0.2 0.7 0.3],'FaceAlpha',0.10,'EdgeColor','k','LineWidth',1)
plot([-1.1 1.1],[0 0],'Color',cinza,'LineWidth',0.5); plot([0 0],[-1.1 1.1],'Color',cinza,'LineWidth',0.5)
plot(real(pz),imag(pz),'x','Color',verm,'MarkerSize',11,'LineWidth',2)
plot(0,0,'o','Color',azul,'MarkerSize',8,'LineWidth',1.5)
axis equal; xlim([-1.15 1.15]); ylim([-1.15 1.15]); grid on; box on
xlabel('Re'); ylabel('Im'); title('$G(z) = 0{,}25z/(z^3-2{,}5z^2+2{,}5z-1)$','FontSize',9)
text(0.25,0.85,'$0{,}75 \pm j0{,}661$','FontSize',9); text(0.72,-0.16,'$z=1$','FontSize',9); text(0.08,0.12,'zero','FontSize',8,'Color',azul)
salva(f,'f6_q3_polos')

%% F8) Mapeamento do eixo jw pelos metodos de discretizacao
f = novafig(9,8.5); hold on
th = linspace(0,2*pi,400);
fill(cos(th),sin(th),[0.2 0.7 0.3],'FaceAlpha',0.12,'EdgeColor','k','LineWidth',1)
plot(0.5+0.5*cos(th),0.5*sin(th),'Color',azul,'LineWidth',1.6)
plot([1 1],[-1.4 1.4],'Color',verm,'LineWidth',1.6)
axis equal; xlim([-1.4 1.6]); ylim([-1.4 1.4]); grid on; box on
xlabel('Re'); ylabel('Im')
legend({'Tustin: c\''irculo unit\''ario','Backward: c\''irculo $|z-0{,}5|=0{,}5$','Forward: reta Re$\{z\}=1$'}, ...
       'Location','southoutside','FontSize',8)
title('Imagem do eixo $j\omega$ no plano $z$','FontSize',9)
salva(f,'f8_mapeamentos')

%% F9) Exercicio CA11: max|z| em funcao de K
f = novafig(16,5);
Kv = linspace(-0.5,1.5,1200); mz = arrayfun(@(K) max(abs(roots([1 -0.6 -0.3 K]))), Kv);
plot(Kv, mz,'Color',azul); hold on; grid on; box on
yline(1,'--','Color',verm); xline([-0.1 0.879],':','Color',cinza,'LineWidth',1)
patch([-0.1 0.879 0.879 -0.1],[0.5 0.5 1 1],[0.2 0.7 0.3],'FaceAlpha',0.15,'EdgeColor','none')
xlabel('$K$'); ylabel('$\max|z_i|$'); ylim([0.5 1.4])
text(0.58,0.64,'$-0{,}1 < K < 0{,}879$','HorizontalAlignment','center')
salva(f,'f9_ca11_ganho')

disp('Figuras geradas.')

function f = iniciaFig(w,h)
    f = figure('Visible','off','Units','centimeters','Position',[2 2 w h],'Color','w');
    try, theme(f,'light'); catch, end
end
