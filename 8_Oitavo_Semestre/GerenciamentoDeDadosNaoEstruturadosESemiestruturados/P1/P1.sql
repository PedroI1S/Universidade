-- PEDRO MARIANO DOS SANTOS - 2562790

-- 1. O setor de segurança detectou um aumento de extravios em cargas pesadas (acima de
-- 400kg). Eles precisam consultar constantemente encomendas com status extraviado.

EXPLAIN ANALYZE
SELECT id,
       codigo_rastreio,
       origem_destino,
       status,
       peso_kg,
       detalhes_carga,
       data_postagem
FROM rastreio_encomendas
WHERE status = 'extraviado' AND peso_kg > 400;

-- 1A. Crie um índice chamado idx_extravios_pesados que indexe apenas encomendas
-- com status 'extraviado' e peso acima de 400kg.

CREATE INDEX idx_extravios_pesados on rastreio_encomendas (status, peso_kg)
WHERE status = 'extraviado' AND peso_kg > 400;
-- tempo de execução sequencial = 88.358 ms x tempo de execução indexado = 29.790 ms

-- 1B. Explique por que, neste cenário de dados reais, um índice parcial é superior a um
-- índice B-Tree comum na coluna status.

-- R: Um índice parcial é superior a um índice B-Tree comum na coluna status porque 
-- ele só indexa as linhas que atendem a uma condição específica.
-- Neste caso, o índice parcial indexa apenas as encomendas com status 'extraviado' e peso acima de 400kg.
-- Isso reduz o tamanho do índice e melhora o desempenho das consultas que utilizam essa condição.

-- 2. Uma query de fechamento diário busca o codigo_rastreio filtrando pela data_postagem.

EXPLAIN ANALYZE
SELECT codigo_rastreio
FROM rastreio_encomendas
WHERE data_postagem::date = '2023-01-01';

-- 2A. Crie um índice que permita ao PostgreSQL realizar um Index Only Scan para esta
-- consulta

CREATE INDEX idx_fechamento_diario ON rastreio_encomendas (data_postagem, codigo_rastreio);
-- na linha 10 do explain analize ocorre uma busca sequencial paralela em rastrei_encomendas, tempo total 96,369ms
-- ja apos indexar nessa mesma linha ocorre um index scan paralelo, tempo total 65,242ms

-- 2B. Execute o EXPLAIN ANALYZE e prove que o banco não acessou a tabela principal
-- (Heap) para retornar o código de rastreio.

-- R: Evidenciado na linha 13 do EXPLAIN ANALYZE apos a criação do indice, Heap Fetches = 0, ou seja, não houve acesso a tabela principal (Heap) para retornar o código de rastreio.

-- 3. O usuário muitas vezes digita o nome do porto de origem errado (ex: "Sants" em vez de
-- "Santos").
SET pg_trgm.similarity_threshold = 0.03; -- MUITO TEXTO, DEMOREI PRA VER ALGUMA COISA.

-- 3A. Implemente Busca Textual na coluna origem_destino.
EXPLAIN ANALYZE
SELECT id,
        codigo_rastreio,
        origem_destino, 
        status,
        peso_kg,
        detalhes_carga,
        data_postagem
FROM rastreio_encomendas
WHERE origem_destino % 'Sants';

-- 3B. Crie um índice que permita buscar encomendas por similaridade no nome do
-- destino, ordenando pelo mais próximo.
CREATE INDEX idx_rastreio_origem_destino_trgm ON rastreio_encomendas USING GIST (origem_destino gist_trgm_ops);
SELECT id,
        codigo_rastreio,
        origem_destino, 
        status,
        peso_kg,
        detalhes_carga,
        data_postagem
FROM rastreio_encomendas
WHERE origem_destino % 'Sã Paul'
ORDER BY origem_destino <-> 'Sã Paul';

-- 4. A tabela auditoria_operacoes cresce 1GB por mês. Um índice B-Tree na data_evento
-- ocuparia centenas de MB.

EXPLAIN ANALYZE
SELECT id,
         data_evento,
         operador_id,
         tipo_evento,
         log_json
FROM auditoria_operacoes
WHERE data_evento::date = '2023-01-01';

-- 4A. Crie um índice que ocupe menos espaço para indexar a coluna data_evento com o
-- parâmetro pages_per_range = 32.
CREATE INDEX idx_auditoria_data_evento ON auditoria_operacoes USING BRIN (data_evento) WITH (pages_per_range = 32);

--4B. Utilize a consulta pg_relation_size para comparar o tamanho deste índice com um
-- índice B-Tree criado na mesma coluna. Justifique por que o novo índice funciona
-- bem neste caso específico de inserção.
CREATE INDEX idx_auditoria_data_evento_btree ON auditoria_operacoes (data_evento);

SELECT pg_relation_size('idx_auditoria_data_evento') AS tamanho_indice;
SELECT pg_relation_size('idx_auditoria_data_evento_btree') AS tamanho_indice_btree;
-- R: O indice BRIN 24576 bytes, enquanto o B-tree 11255808 bytes.
-- O índice BRIN funciona bem neste caso específico de inserção porque ele é projetado para trabalhar
-- com grandes volumes de dados que são inseridos em ordem sequencial, como é o caso da tabela auditoria_operacoes,
-- onde os eventos são registrados cronologicamente. O índice BRIN ocupa menos espaço e permite consultas eficientes 
-- em intervalos de datas.

-- 5. A diretoria quer um relatório detalhado das dimensões das cargas internacionais.
-- 5A. Escreva uma consulta utilizando CTE que:
-- ○ Extraia do campo detalhes_carga os campos altura, largura e a primeira tag do array.
-- ○ Filtre na consulta principal apenas encomendas onde a tag extraída seja 'internacional'.

EXPLAIN ANALYZE
WITH cte_dimensoes AS (
    SELECT
        id,
        codigo_rastreio,
        origem_destino,
        status,
        peso_kg,
        detalhes_carga->'dimensoes'->>'altura' AS altura,
        detalhes_carga->'dimensoes'->>'largura' AS largura,
        detalhes_carga->'tags'->>0 AS primeira_tag,
        data_postagem
    FROM rastreio_encomendas
)
SELECT *
FROM cte_dimensoes
WHERE primeira_tag = 'internacional';
-- EXECUTION TIME: 131,002s

-- 5B. Execute a consulta duas vezes: uma com a CTE padrão e outra forçando
-- MATERIALIZED.

EXPLAIN ANALYZE
WITH cte_dimensoes AS MATERIALIZED (
    SELECT
        id,
        codigo_rastreio,
        origem_destino,
        status,
        peso_kg,
        detalhes_carga->'dimensoes'->>'altura' AS altura,
        detalhes_carga->'dimensoes'->>'largura' AS largura,
        detalhes_carga->'tags'->>0 AS primeira_tag,
        data_postagem
    FROM rastreio_encomendas
)
SELECT *
FROM cte_dimensoes
WHERE primeira_tag = 'internacional';
-- EXECUTION TIME: 318,010s

-- 5C. Responda: O filtro de tag = 'internacional' sofreu Predicate Pushdown em qual dos
-- casos? Como isso impactou o Execution Time?

-- R: O filtro de tag = 'internacional' sofreu Predicate Pushdown no caso da CTE padrão.
-- Isso significa que o filtro foi aplicado antes da materialização da CTE, 
-- permitindo que apenas as linhas relevantes fossem processadas na consulta principal.
-- Como resultado, o tempo de execução foi significativamente menor (131,002s)
-- em comparação com a CTE materializada (318,010s), onde o filtro foi aplicado após a materialização,
-- resultando em mais dados sendo processados e aumentando o tempo de execução.

-- 5D. Como podemos indexar esta consulta?
CREATE INDEX idx_detalhes_carga_tags ON rastreio_encomendas ((detalhes_carga->'tags'->>0));
