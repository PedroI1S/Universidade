"""Reproduz a análise do ensaio de tração e gera figuras, CSV e relatório.

Dependências: numpy, matplotlib, openpyxl (leitura), reportlab.
Executar: python resolver_tracao.py
"""
from pathlib import Path
import csv
import json
import sys
import math
import os
import re

# Usa dependências temporárias somente quando estiverem disponíveis nesta máquina.
extra = Path('/tmp/tracao_20261105/python_packages')
if extra.exists():
    sys.path.insert(0, str(extra))
import numpy as np
import openpyxl
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph, Table, TableStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import ImageReader

BASE = Path(__file__).resolve().parent
OUT = BASE / 'Resolucao'
OUT.mkdir(exist_ok=True)
SOURCE = BASE / 'Dados do Ensaio de Tração.xlsx'
wb = openpyxl.load_workbook(SOURCE, read_only=True, data_only=True)
raw = list(wb['dados'].values)
assert raw[0] == ('Force (N)', 'Distance (mm)')
data = np.array(raw[1:], dtype=float)
wb.close()
force, displacement = data.T
assert data.shape == (12503, 2) and np.isfinite(data).all()
assert np.all(np.diff(displacement) > 0)
area, length, nu, offset = 2.5, 110.0, 0.5, 0.002
# Parâmetros confirmados para a resolução: A₀ = 2,5 mm²; L₀ = 110 mm; ν = 0,5.
# Adota-se que o registro cobre o ensaio completo até a ruptura.
# Preserva o mesmo trecho de observações, independentemente do comprimento útil.
strain, stress = displacement / length, force / area
fit = (displacement >= 0.2) & (displacement <= 0.4)
first, last = np.flatnonzero(fit)[[0, -1]]
E, intercept = np.polyfit(strain[fit], stress[fit], 1)
r2 = 1 - np.sum((stress[fit]-E*strain[fit]-intercept)**2)/np.sum((stress[fit]-stress[fit].mean())**2)
residual = stress - (E * (strain - offset) + intercept)
crossings = np.flatnonzero((residual[:-1] >= 0) & (residual[1:] < 0) & (strain[:-1] > strain[last]))
assert len(crossings) > 0
i = int(crossings[0])
t = residual[i] / (residual[i] - residual[i+1])
yield_strain = strain[i] + t * (strain[i+1] - strain[i])
yield_stress = stress[i] + t * (stress[i+1] - stress[i])
G = E / (2 * (1+nu))
resilience = yield_stress**2 / (2*E)
increments = np.r_[0, np.diff(strain) * (stress[1:]+stress[:-1])/2]
energy = np.cumsum(increments)
recorded_energy = float(energy[-1])
work_j = float(np.trapezoid(force, displacement)/1000)
assert math.isclose(work_j/(area*length*1e-9)/1e6, recorded_energy, rel_tol=1e-12)
assert math.isclose(yield_stress, E*(yield_strain-offset)+intercept, rel_tol=1e-12)
peak = int(np.argmax(stress))
sensitivity = []
for lo, hi in [(0.2,0.4),(0.2,0.6),(0.3,0.6)]:
    m = (displacement>=lo)&(displacement<=hi)
    a,b = np.polyfit(strain[m], stress[m],1)
    sensitivity.append([lo,hi,float(a)])
result = dict(n=len(force), area=area, length=length, nu=nu, offset=offset,
              E=float(E), intercept=float(intercept), r2=float(r2), G=float(G),
              fit_start=int(first), fit_end=int(last), yield_index=i, fraction=float(t),
              yield_strain=float(yield_strain), yield_stress=float(yield_stress),
              resilience=float(resilience), recorded_energy=recorded_energy,
              final_strain=float(strain[-1]), final_stress=float(stress[-1]),
              max_force=float(force[peak]), max_stress=float(stress[peak]),
              peak_strain=float(strain[peak]), peak_index=peak, work_j=work_j,
              sensitivity=sensitivity, nu_status='ν = 0,5 confirmado na anotação do PDF.',
              toughness=recorded_energy,
              fracture_assumption='Registro adotado como ensaio completo até a ruptura.')
(OUT/'resultados.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
# Intermediário tipado para o construtor Excel; observações originais preservadas.
(OUT/'dados_para_planilha.json').write_text(json.dumps(data.tolist()),encoding='utf-8')
with (OUT/'dados_calculados.csv').open('w',newline='',encoding='utf-8-sig') as f:
    w=csv.writer(f,delimiter=';')
    w.writerow(['Força (N)','Deslocamento (mm)','Deformação (mm/mm)','Tensão (MPa)','Energia incremental (MJ/m³)','Energia acumulada (MJ/m³)'])
    w.writerows(zip(force,displacement,strain,stress,increments,energy))

def pt(value, decimals=3):
    return f'{value:,.{decimals}f}'.replace(',','X').replace('.',',').replace('X','.')

BLUE, ORANGE, GRAY = '#175A82', '#B64922', '#51616E'
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.spines.top':False,
                     'axes.spines.right':False,'axes.labelcolor':'#263845','text.color':'#263845',
                     'axes.edgecolor':'#BCC6CC','grid.color':'#E4E9ED','grid.linewidth':0.6})
percent = FuncFormatter(lambda v,pos: pt(v*100,0))
fig,ax=plt.subplots(figsize=(9.3,4.3),layout='constrained')
ax.fill_between(strain,stress,color=BLUE,alpha=.12,label='Área de tenacidade')
ax.plot(strain,stress,color=BLUE,lw=1.8,label='Dados experimentais')
ax.scatter([yield_strain,strain[peak],strain[-1]],[yield_stress,stress[peak],stress[-1]],
           c=[ORANGE,BLUE,GRAY],s=30,zorder=4)
ax.annotate(f'Rp0,2 = {pt(yield_stress,2)} MPa', (yield_strain,yield_stress),
            xytext=(.025,5.8),arrowprops={'arrowstyle':'-','color':ORANGE},color=ORANGE)
ax.annotate(f'Pico = {pt(stress[peak],2)} MPa', (strain[peak],stress[peak]),
            xytext=(.08,29),arrowprops={'arrowstyle':'-','color':BLUE})
ax.annotate('Fim do registro adotado\ncomo limite de ruptura', (strain[-1],stress[-1]),
            xytext=(.105,18.5),arrowprops={'arrowstyle':'-','color':GRAY},color=GRAY)
ax.text(.055,11,f'Tenacidade Uₜ = {pt(recorded_energy,3)} MJ/m³',color=BLUE)
ax.set(xlim=(0,.175),ylim=(0,32),xlabel='Deformação de engenharia ε (%)',ylabel='Tensão de engenharia σ (MPa)')
ax.xaxis.set_major_formatter(percent); ax.grid(True); ax.set_axisbelow(True)
fig.savefig(OUT/'grafico_tensao_deformacao.png',dpi=240)
plt.close(fig)

fig,ax=plt.subplots(figsize=(9.3,4.0),layout='constrained')
ax.plot(strain,stress,color=BLUE,lw=1.8,label='Dados experimentais')
xx=np.linspace(0,.022,250)
ax.plot(xx,E*xx+intercept,color=GRAY,lw=1.3,ls='--',label='Reta ajustada: σ = Eε + b')
ax.plot(xx,E*(xx-offset)+intercept,color=ORANGE,lw=1.3,ls='--',label='Reta deslocada em 0,2%')
ax.scatter(strain[fit][::8],stress[fit][::8],s=12,c='#30957B',label='Trecho do ajuste (ΔL de 0,2 a 0,4 mm)',zorder=4)
ax.scatter([yield_strain],[yield_stress],c=ORANGE,s=32,zorder=5)
ax.annotate(f'Rp0,2 = {pt(yield_stress,3)} MPa\nε = {pt(yield_strain*100,3)}%',
            (yield_strain,yield_stress),xytext=(.014,6.5),color=ORANGE,
            arrowprops={'arrowstyle':'-','color':ORANGE})
ax.set(xlim=(0,.022),ylim=(0,18),xlabel='Deformação de engenharia ε (%)',ylabel='Tensão de engenharia σ (MPa)')
ax.xaxis.set_major_formatter(FuncFormatter(lambda v,pos:pt(v*100,1)))
ax.grid(True); ax.set_axisbelow(True); ax.legend(loc='upper left',frameon=False,fontsize=8.2)
fig.savefig(OUT/'grafico_modulo_escoamento.png',dpi=240)
plt.close(fig)

fontroot=Path('/System/Library/Fonts/Supplemental')
if (fontroot/'Arial.ttf').exists():
    for name,file in [('Body','Arial.ttf'),('BodyBold','Arial Bold.ttf'),('BodyItalic','Arial Italic.ttf')]:
        pdfmetrics.registerFont(TTFont(name,str(fontroot/file)))
else:
    from matplotlib import font_manager
    for name,style in [('Body','normal'),('BodyBold','bold'),('BodyItalic','normal')]:
        pdfmetrics.registerFont(TTFont(name,font_manager.findfont(font_manager.FontProperties(family='DejaVu Sans',weight=style))))
pdfmetrics.registerFontFamily('Body',normal='Body',bold='BodyBold',italic='BodyItalic',boldItalic='BodyBold')
W,H=595.276,841.89
c=canvas.Canvas(str(OUT/'Relatorio_Ensaio_Tracao.pdf'),pagesize=(W,H))
c.setTitle('Ensaio de tração de PEAD - tensão, deformação e propriedades')
c.setAuthor('Resolução da atividade complementar')
styles={
    'body':ParagraphStyle('body',fontName='Body',fontSize=10,leading=14,textColor=HexColor('#263845'),spaceAfter=6),
    'small':ParagraphStyle('small',fontName='Body',fontSize=8.4,leading=11.5,textColor=HexColor(GRAY)),
    'sub':ParagraphStyle('sub',fontName='BodyBold',fontSize=12,leading=16,textColor=HexColor(BLUE)),
}
LEFT,RIGHT=43,552

def safe_math(text):
    # Arial não contém vários algarismos subscritos Unicode; usa a marcação do PDF.
    subs=str.maketrans('₀₁₂₃₄₅₆₇₈₉₊₋ₜᵣᵢ','0123456789+-tri')
    supers=str.maketrans('⁻⁷','-7')
    text=re.sub('[₀₁₂₃₄₅₆₇₈₉₊₋ₜᵣᵢ]+',lambda m:'<sub>'+m[0].translate(subs)+'</sub>',text)
    return re.sub('[⁻⁷]+',lambda m:'<super>'+m[0].translate(supers)+'</super>',text)

def paragraph(text,y,style='body',width=509,x=LEFT):
    p=Paragraph(safe_math(text),styles[style]); _,h=p.wrap(width,900); p.drawOn(c,x,y-h); return y-h-7

def page(title,kicker,n):
    c.setFillColor(HexColor(BLUE)); c.setFont('BodyBold',9); c.drawString(LEFT,H-42,kicker.upper())
    c.setFillColor(HexColor('#172F40')); c.setFont('BodyBold',20); c.drawString(LEFT,H-73,title)
    c.setStrokeColor(HexColor('#CBD6DD')); c.line(LEFT,H-88,RIGHT,H-88)
    c.setFillColor(HexColor(GRAY)); c.setFont('Body',8); c.drawString(LEFT,27,'Estática e Mecânica dos Materiais | Atividade complementar')
    c.drawRightString(RIGHT,27,f'{n} / 3')
    return H-108

def table(rows,y,widths):
    ss=ParagraphStyle('cell',parent=styles['small'],fontSize=9,leading=12,textColor=HexColor('#263845'))
    cells=[[Paragraph(safe_math(str(v)),ss) for v in row] for row in rows]
    t=Table(cells,colWidths=widths,hAlign='LEFT')
    t.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),HexColor('#E7EEF3')),
                           ('LINEBELOW',(0,0),(-1,0),.6,HexColor('#B9C7D0')),
                           ('LINEBELOW',(0,1),(-1,-1),.35,HexColor('#E0E6EB')),
                           ('VALIGN',(0,0),(-1,-1),'TOP'),('LEFTPADDING',(0,0),(-1,-1),7),
                           ('RIGHTPADDING',(0,0),(-1,-1),7),('TOPPADDING',(0,0),(-1,-1),7),
                           ('BOTTOMPADDING',(0,0),(-1,-1),7)]))
    _,h=t.wrap(509,900); t.drawOn(c,LEFT,y-h); return y-h-12

y=page('Ensaio de tração de PEAD','Resultados e alcance da análise',1)
y=paragraph('Material: polietileno de alta densidade. Tensão e deformação de engenharia calculadas com <b>A₀ = 2,5 mm²</b> e <b>L₀ = 110 mm</b>, conforme correção solicitada. Foram utilizados os 12.503 pares de dados, sem suavização ou exclusão na integração.',y)
y=table([
    ['<b>Propriedade</b>','<b>Resultado</b>','<b>Critério / alcance</b>'],
    ['Limite convencional de escoamento',f'<b>{pt(yield_stress,3)} MPa</b>','Rp0,2; reta deslocada em 0,2%.'],
    ['Módulo de elasticidade, E',f'<b>{pt(E,3)} MPa</b>','Ajuste com ΔL de 0,2 a 0,4 mm.'],
    ['Módulo de cisalhamento, G',f'<b>{pt(G,3)} MPa</b>','ν = 0,5 do PDF; elasticidade isotrópica.'],
    ['Módulo de resiliência estimado',f'<b>{pt(resilience*1000,3)} kJ/m³</b>','Estimativa elástica: Rp0,2² / (2E).'],
    ['Módulo de tenacidade, Uₜ',f'<b>{pt(recorded_energy,3)} MJ/m³</b>','Integral da curva; registro adotado até a ruptura.'],
],y,[178,123,208])
chart_height=235
c.drawImage(str(OUT/'grafico_tensao_deformacao.png'),LEFT,y-chart_height,width=509,height=chart_height,mask='auto')
y-=chart_height+12
y=paragraph('<b>Leitura da curva.</b> A tensão máxima registrada é '+pt(stress[peak],4)+' MPa, em ε = '+pt(strain[peak]*100,3)+'%. O pico e o limite convencional Rp0,2 usam critérios distintos. A tensão no último ponto é '+pt(stress[-1],4)+' MPa, em ε = '+pt(strain[-1]*100,3)+'%.',y)
y=paragraph('<b>Parâmetros e premissas.</b> Seção retangular de 2,5 mm × 1 mm, A₀ = 2,5 mm², L₀ = 110 mm e ν = 0,5. Adota-se a planilha como o registro completo até a ruptura, com integração até o último ponto disponível, e o critério convencional de offset de 0,2% para o escoamento.',y,'small')
assert y>42,y
c.showPage()

y=page('Conversão, elasticidade e escoamento','Método de cálculo',2)
y=paragraph('1. Tensão e deformação de engenharia',y,'sub')
y=paragraph('σᵢ = Fᵢ / A₀ = Fᵢ / 2,5, em N/mm² = MPa.<br/>εᵢ = ΔLᵢ / L₀ = ΔLᵢ / 110, em mm/mm. Em porcentagem: 100εᵢ.<br/>Exemplo: F = 12,7245 N e ΔL = 0,499 mm resultam em σ = 5,0898 MPa e ε = '+pt(0.499/length,8)+' = '+pt(0.499/length*100,5)+'%.',y)
y=paragraph('2. Módulo de elasticidade por regressão linear',y,'sub')
y=paragraph('Os primeiros pontos apresentam mudanças de inclinação e irregularidades. Preservou-se o trecho entre ΔL = '+pt(displacement[first],3)+' e '+pt(displacement[last],3)+' mm, agora com ε de '+pt(strain[first],6)+' a '+pt(strain[last],6)+' ('+str(int(fit.sum()))+' observações; linhas '+str(first+2)+' a '+str(last+2)+' do Excel original). Ajustou-se σ = Eε + b por mínimos quadrados, sem impor passagem pela origem.',y)
y=paragraph('<b>σ = '+pt(E,6)+' ε + '+pt(intercept,6)+' [MPa]; R² = '+pt(r2,6)+'.</b><br/>O coeficiente angular fornece E. O intercepto foi mantido nas retas de ajuste e de offset. Trata-se de estimativa dependente do trecho selecionado, sem declaração de conformidade normativa.',y)
y=paragraph('3. Limite convencional por offset de 0,2%',y,'sub')
y=paragraph('O desenho do PDF indica a saída do trecho aproximadamente linear, sem critério numérico para localizar esse ponto. Para obter um resultado reprodutível, adotou-se <b>Rp0,2</b>, usando a interseção da curva com σ<sub>off</sub> = E(ε - 0,002) + b. É uma convenção adicional à orientação do professor [3, 4].',y)
chart_height=218
c.drawImage(str(OUT/'grafico_modulo_escoamento.png'),LEFT,y-chart_height,width=509,height=chart_height,mask='auto')
y-=chart_height+9
y=paragraph('A troca de sinal do resíduo rᵢ = σᵢ - σ<sub>off,i</sub> ocorre entre as linhas '+str(i+2)+' e '+str(i+3)+' do arquivo original. Interpolação linear: t = rᵢ/(rᵢ - rᵢ₊₁) = '+pt(t,6)+'. Assim, <b>ε<sub>0,2</sub> = '+pt(yield_strain,8)+'</b> e <b>Rp0,2 = '+pt(yield_stress,6)+' MPa</b>.',y)
y=paragraph('<b>Dependência do ajuste.</b> Usando ΔL de 0,2 a 0,6 mm obtém-se E = '+pt(sensitivity[1][2],2)+' MPa; com ΔL de 0,3 a 0,6 mm, E = '+pt(sensitivity[2][2],2)+' MPa. Essa variação não é um intervalo estatístico de confiança. O valor obtido a partir de “Distance” é aparente caso esse deslocamento inclua deformação das garras e da máquina.',y,'small')
assert y>42,y
c.showPage()

y=page('Cisalhamento e energia por volume','Interpretação e verificações',3)
y=paragraph('4. Módulo de cisalhamento',y,'sub')
y=paragraph('Para o modelo elástico isotrópico, G = E/[2(1 + ν)]. Com <b>ν = 0,5 confirmado no PDF</b>: <b>G = E/3 = '+pt(G,6)+' MPa</b>. O coeficiente de Poisson é adimensional; ν = 0,5 representa a idealização incompressível. G é calculado a partir de E e do ν fornecido, sem medição independente por cisalhamento.',y)
y=paragraph('5. Módulo de resiliência',y,'sub')
y=paragraph('No modelo linear elástico, a energia recuperável por volume é Uᵣ = σ²/(2E). Usando Rp0,2 como tensão de referência: <b>Uᵣ ≈ '+pt(resilience,6)+' MPa = '+pt(resilience,6)+' MJ/m³ = '+pt(resilience*1000,3)+' kJ/m³</b>.',y)
y=paragraph('Como Rp0,2 já admite deformação residual convencional de 0,2%, esta é uma <b>estimativa</b> elástica na tensão escolhida. A área total sob a curva até Rp0,2 inclui a parcela não linear e não equivale automaticamente à energia recuperável. Sem descarregamento, não se determina diretamente a resiliência real do PEAD viscoelástico. O intercepto do ajuste corresponde a ε₀ = -b/E; a expressão acima usa a deformação elástica relativa a essa origem.',y)
y=paragraph('6. Tenacidade e integração dos dados',y,'sub')
y=paragraph('O módulo de tenacidade é Uₜ = ∫₀<super>εruptura</super> σ dε. Adotando o registro como completo até a ruptura, aplicou-se a regra dos trapézios aos 12.503 pontos:<br/><b>Uₜ = Σ [(σᵢ + σᵢ₋₁)/2] (εᵢ - εᵢ₋₁) = '+pt(recorded_energy,9)+' MJ/m³.</b>',y)
y=paragraph('O limite de integração adotado é o último ponto da planilha: ΔL = 18,058 mm (ε = '+pt(strain[-1],8)+'), com força de 66,2956 N. Pela premissa de ensaio completo, a área integrada representa o <b>módulo de tenacidade até a ruptura</b>. Não se adicionou uma queda de carga ou qualquer trecho extrapolado após o último ponto.',y)
y=paragraph('Conferência independente das unidades e da área',y,'sub')
y=paragraph('V₀ = A₀L₀ = 275 mm³ = 2,75 × 10⁻⁷ m³.<br/>W = ∫ F d(ΔL) = '+pt(work_j,9)+' J.<br/>W/V₀ = '+pt(recorded_energy*1e6,3)+' J/m³ = '+pt(recorded_energy,9)+' MJ/m³, coincidente com a integração de σ × ε. Não foram identificados valores ausentes ou deslocamentos repetidos/decrescentes.',y)
y=paragraph('Fontes e condições de interpretação',y,'sub')
refs=[
    '[1] Dados do Ensaio de Tração.xlsx, aba “dados”, linhas 2 a 12504. Força em N e deslocamento em mm. Geometria: enunciado da atividade.',
    '[2] Tensão x Deformação.pdf, 2 páginas: método gráfico, integrais, seção retangular de 2,5 mm × 1 mm, L₀ = 110 mm e ν = 0,5. Premissas adotadas: offset de 0,2% e registro completo até a ruptura.',
    '[3] Instron. Offset Yield Strength. <link href="https://www.instron.com/en/resources/glossary/offset-yield-strength/" color="#175A82">Definição do limite convencional por offset</link>.',
    '[4] Amjadi, M.; Fatemi, A. (2020). Tensile Behavior of High-Density Polyethylene Including the Effects of Processing Technique, Thickness, Temperature, and Strain Rate. <link href="https://doi.org/10.3390/polym12091857" color="#175A82">Polymers 12(9), 1857</link>. Emprega Rp0,2 em ensaios de PEAD.',
    '[5] Vídeo indicado na atividade: <link href="https://youtu.be/yCCmpISGzq8" color="#175A82">Ensaio de Tração de um corpo polimérico</link>. Referência ilustrativa; não utilizado como fonte dos resultados numéricos.',
]
for ref in refs: y=paragraph(ref,y,'small')
assert y>42,y
c.showPage(); c.save()

md=f'''# Ensaio de tração de PEAD

Área inicial: **2,5 mm²**. Comprimento útil: **110 mm**, conforme correção do usuário e anotação do PDF.

O PDF confirma **ν = 0,5**, utilizado no cálculo de G. A seção indicada é retangular: **2,5 mm × 1 mm**, com área de **2,5 mm²**.

Adotam-se o **critério de offset de 0,2%** para o limite convencional de escoamento e a premissa de que **a planilha contém o registro completo do ensaio até a ruptura**. A integração utiliza todos os pontos disponíveis, sem extrapolar além do último registro.

## Resultados

| Propriedade | Resultado | Interpretação |
|---|---:|---|
| Limite convencional de escoamento, Rp0,2 | {pt(yield_stress,3)} MPa | Offset de 0,2%, critério explicitamente adotado |
| Módulo de elasticidade, E | {pt(E,3)} MPa | Mesmo trecho experimental, ΔL de 0,2 a 0,4 mm |
| Módulo de cisalhamento, G | {pt(G,3)} MPa | ν = 0,5 do PDF; elasticidade isotrópica |
| Resiliência estimada, Uᵣ | {pt(resilience*1000,3)} kJ/m³ | Rp0,2²/(2E), estimativa elástica |
| Tenacidade até a ruptura, Uₜ | {pt(recorded_energy,6)} MJ/m³ | Integral experimental até ε = {strain[-1]:.8f}, sob a premissa de registro completo até a ruptura |

![Tensão × deformação](grafico_tensao_deformacao.png)

## Memória de cálculo

1. Tensão de engenharia: σ = F/2,5, em MPa. Deformação: ε = ΔL/110, em mm/mm. Os 12.503 pares de dados originais foram preservados.
2. Ajuste linear por mínimos quadrados: σ = {E:.9f} ε + {intercept:.9f} [MPa], R² = {r2:.9f}, com {fit.sum()} pontos (linhas {first+2} a {last+2} do arquivo original). O início da curva apresenta irregularidades; não se impôs passagem pela origem.
3. Rp0,2: interseção com σ_off = E(ε - 0,002) + b. Interpolação entre as linhas {i+2} e {i+3}, com t = {t:.9f}. Resultado: ε = {yield_strain:.9f} e σ = {yield_stress:.9f} MPa. O desenho do professor não especifica offset; essa convenção foi acrescentada para tornar a escolha reprodutível. Não se afirma que este valor seja o limite elástico medido por descarregamento.
4. G = E/[2(1 + 0,5)] = E/3 = {G:.9f} MPa. A relação supõe elasticidade isotrópica e usa ν = 0,5 confirmado no PDF. Trata-se de uma propriedade derivada de E e do ν fornecido, sem medição independente por cisalhamento.
5. Uᵣ ≈ Rp0,2²/(2E) = {resilience:.9f} MPa = {resilience:.9f} MJ/m³. É uma estimativa da parcela elástica na tensão convencional, que já admite deformação residual. A energia recuperável real requer um ciclo de descarregamento. A fórmula considera a origem elástica extrapolada ε₀ = -b/E.
6. Uₜ = Σ[(σᵢ+σᵢ₋₁)/2]·(εᵢ-εᵢ₋₁) = {recorded_energy:.9f} MJ/m³, adotando o registro completo até a ruptura. Regra dos trapézios em todos os pontos, sem ajustar uma lei de potência à região não linear e sem acrescentar dados após o fim do registro.

![Ajuste elástico e escoamento convencional](grafico_modulo_escoamento.png)

## Alcance e verificações

- Tensão máxima registrada: {stress[peak]:.6f} MPa, em ε = {strain[peak]:.6f} ({strain[peak]*100:.3f}%). O pico é distinto do critério Rp0,2. Se for adotado o pico como escoamento do polímero, obtém-se {stress[peak]:.6f} MPa, sob outra definição.
- Último ponto: F = {force[-1]:.4f} N, ΔL = {displacement[-1]:.3f} mm, σ = {stress[-1]:.6f} MPa. Adotou-se esse ponto como limite de integração até a ruptura, conforme a premissa definida para a atividade. Não se inventou uma queda de carga após esse ponto.
- V₀ = 275 mm³. W = ∫F d(ΔL) = {work_j:.9f} J. W/V₀ = {recorded_energy:.9f} MJ/m³, verificando independentemente a área sob σ × ε.
- Os deslocamentos são estritamente crescentes; não há células numéricas ausentes. Não foram excluídos pontos da integração.
- Sensibilidade de E à janela de deslocamento: 0,2 a 0,6 mm → {sensitivity[1][2]:.3f} MPa; 0,3 a 0,6 mm → {sensitivity[2][2]:.3f} MPa. Isso não é um intervalo estatístico de confiança.
- A coluna Distance foi tratada como ΔL, conforme a atividade. Se representar movimento do travessão, o resultado inclui possíveis efeitos das garras e da máquina. Não se declara conformidade ASTM/ISO nem se corrigem efeitos sem dados instrumentais.

## Fontes

- Dados do Ensaio de Tração.xlsx, aba dados, e Tensão x Deformação.pdf (arquivos fornecidos).
- [Instron: Offset Yield Strength](https://www.instron.com/en/resources/glossary/offset-yield-strength/).
- [Amjadi e Fatemi (2020), Polymers 12(9), 1857](https://doi.org/10.3390/polym12091857): exemplo de aplicação do critério Rp0,2 a PEAD.
- [Vídeo indicado pelo professor](https://youtu.be/yCCmpISGzq8), referência ilustrativa, sem extração de resultados numéricos.

## Arquivos

O PDF apresenta a resolução; o Excel contém as fórmulas e o gráfico editável; o CSV contém todos os pontos convertidos. Para refazer a análise e as figuras, executar `../resolver_tracao.py` com Python e as dependências numpy, matplotlib, openpyxl e reportlab.
'''
(OUT/'Resolucao_Tracao.md').write_text(md,encoding='utf-8')
print(json.dumps(result,ensure_ascii=False,indent=2))
print('Relatório, CSV e gráficos salvos em:',OUT)
