-- 1.Crie um índice chamado idx_produtos_ativos que indexe apenas os produtos com status = 'ativo'. Demonstre a diferença de performance em uma query filtrando por esse status.

EXPLAIN ANALYZE 
SELECT * FROM produtos
WHERE status = 'ativo';

CREATE INDEX idx_produtos_ativos ON produtos (id)
WHERE status = 'ativo';

-- 2.Crie um índice composto em (categoria_id, preco). Em seguida, teste uma alternativa criando um índice apenas em (categoria_id) mas utilizando INCLUDE (preco). Explique qual a vantagem do índice de cobertura (Covering Index) neste caso.

EXPLAIN ANALYZE
SELECT preco, categoria_id FROM produtos
WHERE categoria_id = 1 AND preco < 100;

CREATE INDEX idx_produtos_categoria_preco ON produtos (categoria_id, preco);
DROP INDEX idx_produtos_categoria_preco;
CREATE INDEX idx_produtos_categoria_preco_covering ON produtos (categoria_id) INCLUDE (preco);
DROP INDEX idx_produtos_categoria_preco_covering;
-- A vantagem do índice de cobertura (Covering Index) é que ele permite que a consulta seja atendida diretamente pelo índice, sem a necessidade de acessar a tabela base para buscar os dados adicionais 
-- (neste caso, o preço). Isso pode resultar em uma melhoria significativa na performance da consulta, especialmente quando a tabela é grande, pois reduz o número de leituras de disco necessárias.

-- 3.Identifique qual coluna na tabela produtos deve ser indexada para otimizar os joins e as deleções em cascata. Aplique o índice B-Tree padrão.

EXPLAIN ANALYZE
SELECT p.*, c.nome FROM produtos p
JOIN categorias c ON p.categoria_id = c.id;

CREATE INDEX idx_produtos_categoria_id ON produtos (categoria_id);


