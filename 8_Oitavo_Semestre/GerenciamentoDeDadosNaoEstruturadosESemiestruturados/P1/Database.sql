CREATE EXTENSION IF NOT EXISTS pg_trgm;
DROP TABLE IF EXISTS auditoria_operacoes CASCADE;
DROP TABLE IF EXISTS rastreio_encomendas CASCADE;
-- Tabela de Encomendas
CREATE TABLE rastreio_encomendas (
id SERIAL PRIMARY KEY,
codigo_rastreio TEXT NOT NULL,
origem_destino TEXT,
status TEXT CHECK (status IN ('em_transito', 'entregue', 'extraviado',
'aguardando_retirada')),
peso_kg DECIMAL(10,2),
detalhes_carga JSONB,
data_postagem TIMESTAMP NOT NULL
);
-- Tabela de Auditoria
CREATE TABLE auditoria_operacoes (
id BIGSERIAL,
data_evento TIMESTAMP NOT NULL,
operador_id INT,
tipo_evento TEXT,
log_json JSONB
);
-- Inserção de encomendas
INSERT INTO rastreio_encomendas (codigo_rastreio, origem_destino, status, peso_kg,
detalhes_carga, data_postagem)
SELECT
md5(i::text),
'Origem: Porto de ' || (ARRAY['Santos', 'Rotterdam', 'Shanghai',
'Dubai'])[floor(random()*4+1)] ||
'. Destino: Armazém Central de ' || (ARRAY['São Paulo', 'Berlim', 'Nova York',
'Tóquio'])[floor(random()*4+1)] ||
'. Observação: Carga contendo itens de ' || (ARRAY['tecnologia', 'saúde', 'alimentação',
'vestuário'])[floor(random()*4+1)],
(ARRAY['em_transito', 'entregue', 'extraviado',
'aguardando_retirada'])[floor(random()*4+1)],
(random() * 500)::decimal(10,2),
jsonb_build_object(
'tags', (ARRAY[['internacional', 'prioridade_alta'], ['nacional', 'fragil'], ['internacional',
'urgente']])[floor(random()*3+1)],
'dimensoes', jsonb_build_object('altura', random()*100, 'largura', random()*100),
'valor_declarado', (random() * 10000)::int
),
'2023-01-01'::timestamp + (i * interval '1 minute')
FROM generate_series(1, 500000) AS i;
-- Inserção de logs baseada nos dados criados
INSERT INTO auditoria_operacoes (data_evento, operador_id, tipo_evento)
SELECT
data_postagem,
(random()*1000)::int,
'CHECKPOINT_LOG'
FROM rastreio_encomendas;
UPDATE rastreio_encomendas
SET detalhes_carga = detalhes_carga || jsonb_build_object(
'tags', CASE floor(random() * 3)::int
WHEN 0 THEN ARRAY['internacional', 'prioridade_alta']
WHEN 1 THEN ARRAY['nacional', 'fragil']
ELSE ARRAY['internacional', 'urgente']
END
);
-- Atualizar estatísticas para o otimizador
ANALYZE rastreio_encomendas;
ANALYZE auditoria_operacoes;



