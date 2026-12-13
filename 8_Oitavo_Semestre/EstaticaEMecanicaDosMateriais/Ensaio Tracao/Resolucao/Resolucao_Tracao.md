# Ensaio de tração de PEAD

Área inicial: **2,5 mm²**. Comprimento útil: **110 mm**, conforme correção do usuário e anotação do PDF.

O PDF confirma **ν = 0,5**, utilizado no cálculo de G. A seção indicada é retangular: **2,5 mm × 1 mm**, com área de **2,5 mm²**.

Adotam-se o **critério de offset de 0,2%** para o limite convencional de escoamento e a premissa de que **a planilha contém o registro completo do ensaio até a ruptura**. A integração utiliza todos os pontos disponíveis, sem extrapolar além do último registro.

## Resultados

| Propriedade | Resultado | Interpretação |
|---|---:|---|
| Limite convencional de escoamento, Rp0,2 | 11,639 MPa | Offset de 0,2%, critério explicitamente adotado |
| Módulo de elasticidade, E | 1.042,079 MPa | Mesmo trecho experimental, ΔL de 0,2 a 0,4 mm |
| Módulo de cisalhamento, G | 347,360 MPa | ν = 0,5 do PDF; elasticidade isotrópica |
| Resiliência estimada, Uᵣ | 64,993 kJ/m³ | Rp0,2²/(2E), estimativa elástica |
| Tenacidade até a ruptura, Uₜ | 3,742198 MJ/m³ | Integral experimental até ε = 0.16416364, sob a premissa de registro completo até a ruptura |

![Tensão × deformação](grafico_tensao_deformacao.png)

## Memória de cálculo

1. Tensão de engenharia: σ = F/2,5, em MPa. Deformação: ε = ΔL/110, em mm/mm. Os 12.503 pares de dados originais foram preservados.
2. Ajuste linear por mínimos quadrados: σ = 1042.078860465 ε + 0.407483244 [MPa], R² = 0.999856258, com 160 pontos (linhas 163 a 322 do arquivo original). O início da curva apresenta irregularidades; não se impôs passagem pela origem.
3. Rp0,2: interseção com σ_off = E(ε - 0,002) + b. Interpolação entre as linhas 1126 e 1127, com t = 0.765992703. Resultado: ε = 0.012777564 e σ = 11.638554339 MPa. O desenho do professor não especifica offset; essa convenção foi acrescentada para tornar a escolha reprodutível. Não se afirma que este valor seja o limite elástico medido por descarregamento.
4. G = E/[2(1 + 0,5)] = E/3 = 347.359620155 MPa. A relação supõe elasticidade isotrópica e usa ν = 0,5 confirmado no PDF. Trata-se de uma propriedade derivada de E e do ν fornecido, sem medição independente por cisalhamento.
5. Uᵣ ≈ Rp0,2²/(2E) = 0.064993136 MPa = 0.064993136 MJ/m³. É uma estimativa da parcela elástica na tensão convencional, que já admite deformação residual. A energia recuperável real requer um ciclo de descarregamento. A fórmula considera a origem elástica extrapolada ε₀ = -b/E.
6. Uₜ = Σ[(σᵢ+σᵢ₋₁)/2]·(εᵢ-εᵢ₋₁) = 3.742197744 MJ/m³, adotando o registro completo até a ruptura. Regra dos trapézios em todos os pontos, sem ajustar uma lei de potência à região não linear e sem acrescentar dados após o fim do registro.

![Ajuste elástico e escoamento convencional](grafico_modulo_escoamento.png)

## Alcance e verificações

- Tensão máxima registrada: 26.951200 MPa, em ε = 0.144391 (14.439%). O pico é distinto do critério Rp0,2. Se for adotado o pico como escoamento do polímero, obtém-se 26.951200 MPa, sob outra definição.
- Último ponto: F = 66.2956 N, ΔL = 18.058 mm, σ = 26.518240 MPa. Adotou-se esse ponto como limite de integração até a ruptura, conforme a premissa definida para a atividade. Não se inventou uma queda de carga após esse ponto.
- V₀ = 275 mm³. W = ∫F d(ΔL) = 1.029104380 J. W/V₀ = 3.742197744 MJ/m³, verificando independentemente a área sob σ × ε.
- Os deslocamentos são estritamente crescentes; não há células numéricas ausentes. Não foram excluídos pontos da integração.
- Sensibilidade de E à janela de deslocamento: 0,2 a 0,6 mm → 1011.017 MPa; 0,3 a 0,6 mm → 995.561 MPa. Isso não é um intervalo estatístico de confiança.
- A coluna Distance foi tratada como ΔL, conforme a atividade. Se representar movimento do travessão, o resultado inclui possíveis efeitos das garras e da máquina. Não se declara conformidade ASTM/ISO nem se corrigem efeitos sem dados instrumentais.

## Fontes

- Dados do Ensaio de Tração.xlsx, aba dados, e Tensão x Deformação.pdf (arquivos fornecidos).
- [Instron: Offset Yield Strength](https://www.instron.com/en/resources/glossary/offset-yield-strength/).
- [Amjadi e Fatemi (2020), Polymers 12(9), 1857](https://doi.org/10.3390/polym12091857): exemplo de aplicação do critério Rp0,2 a PEAD.
- [Vídeo indicado pelo professor](https://youtu.be/yCCmpISGzq8), referência ilustrativa, sem extração de resultados numéricos.

## Arquivos

O PDF apresenta a resolução; o Excel contém as fórmulas e o gráfico editável; o CSV contém todos os pontos convertidos. Para refazer a análise e as figuras, executar `../resolver_tracao.py` com Python e as dependências numpy, matplotlib, openpyxl e reportlab.
