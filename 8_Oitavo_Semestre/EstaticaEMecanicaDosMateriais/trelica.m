% Treliça - forças nos elementos CH, CG e CF (método dos nós, forma matricial)
% Convenção: força positiva = TRAÇÃO, negativa = COMPRESSÃO
clear; clc;

%% Geometria (m)
nos = {'A','B','C','D','E','F','G','H'};
xy  = [ 0 0;    % A
        3 0;    % B
        6 0;    % C
        9 0;    % D
       12 0;    % E
        9 3;    % F
        6 3;    % G
        3 3];   % H

%% Elementos (pares de nós)
el = {'AB','BC','CD','DE','AH','BH','CH','CG','CF','DF','EF','GH','FG'};
nm = numel(el);
ni = cellfun(@(s) find(strcmp(nos, s(1))), el);
nj = cellfun(@(s) find(strcmp(nos, s(2))), el);

%% Cargas externas (kN) [Fx Fy] em cada nó
P = zeros(8,2);
P(2,:) = [0 -10];   % B
P(3,:) = [0 -15];   % C
P(4,:) = [0 -20];   % D

%% Reações: apoio A (rolete -> Ay) e apoio E (pino -> Ex, Ey)
% Incógnitas: nm forças + Ay + Ex + Ey
nn = numel(nos);
M = zeros(2*nn, nm+3);
b = zeros(2*nn, 1);

for k = 1:nm
    d = xy(nj(k),:) - xy(ni(k),:);
    u = d / norm(d);                      % versor de i para j
    % Tração puxa o nó em direção ao outro nó
    M(2*ni(k)-1:2*ni(k), k) = M(2*ni(k)-1:2*ni(k), k) + u';
    M(2*nj(k)-1:2*nj(k), k) = M(2*nj(k)-1:2*nj(k), k) - u';
end
M(2*1,   nm+1) = 1;   % Ay (nó A)
M(2*5-1, nm+2) = 1;   % Ex (nó E)
M(2*5,   nm+3) = 1;   % Ey (nó E)
b(:) = -reshape(P', [], 1);               % somatório de forças = 0

sol = M \ b;
F = sol(1:nm);
R = sol(nm+1:end);

%% Resultados
fprintf('Reações: Ay = %.2f kN | Ex = %.2f kN | Ey = %.2f kN\n\n', R(1), R(2), R(3));

alvo = {'CH','CG','CF'};
fprintf('%-8s %-12s %s\n', 'Elemento', 'Força (kN)', 'Natureza');
for a = 1:numel(alvo)
    k = find(strcmp(el, alvo{a}));
    f = F(k);
    if abs(f) < 1e-9
        tipo = 'força nula (elemento de força zero)';
    elseif f > 0
        tipo = 'TRAÇÃO';
    else
        tipo = 'COMPRESSÃO';
    end
    fprintf('%-8s %-12.3f %s\n', alvo{a}, abs(f), tipo);
end
