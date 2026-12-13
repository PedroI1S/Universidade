-- 1. Extensões Nativas (Inclusas no 'contrib' do PostgreSQL)
CREATE EXTENSION IF NOT EXISTS pg_trgm; -- Para buscas de similaridade (Questão 8)

-- 2. Limpeza do Ambiente (Opcional)
DROP TABLE IF EXISTS logs_sensores cascade;
DROP TABLE IF EXISTS produtos cascade;
DROP TABLE IF EXISTS categorias cascade;
DROP TABLE IF EXISTS pedidos cascade;

-- 3. Criação das Tabelas
CREATE TABLE categorias (
    id SERIAL PRIMARY KEY,
    nome TEXT NOT NULL
);

CREATE TABLE produtos (
    id SERIAL PRIMARY KEY,
    categoria_id INTEGER REFERENCES categorias(id),
    sku TEXT NOT NULL,
    nome TEXT NOT NULL,
    descricao TEXT,
    preco DECIMAL(10,2),
    status TEXT CHECK (status IN ('ativo', 'inativo', 'esgotado')),
    metadados JSONB -- Para GIN com JSONB
);

CREATE TABLE logs_sensores (
    id BIGSERIAL,
    data_leitura TIMESTAMP NOT NULL,
    equipamento_id INTEGER,
    voltagem NUMERIC
); -- Tabela para BRIN (dados ordenados por tempo)

-- 4. Inserção de Dados em Massa (Bulk Insert)
DO $$
BEGIN
    -- Inserindo 50 Categorias
    INSERT INTO categorias (nome) 
    SELECT 'Categoria ' || i FROM generate_series(1, 50) i;

    -- Inserindo 100.000 Produtos
    INSERT INTO produtos (categoria_id, sku, nome, descricao, preco, status, metadados)
    SELECT 
        (random() * 49 + 1)::int,
        upper(substring(md5(random()::text) from 1 for 8)),
        'Produto ' || i,
        'Descrição detalhada do item ' || i || '. Ideal para testes de busca textual e indexação avançada no PostgreSQL.',
        (random() * 1000)::decimal(10,2),
        (ARRAY['ativo', 'inativo', 'esgotado'])[floor(random() * 3 + 1)],
        jsonb_build_object('tags', ARRAY['premium', 'novo', 'promocao'], 'cor', 'azul', 'versao', i % 5)
    FROM generate_series(1, 100000) i;

    -- Inserindo 500.000 Logs (Dados sequenciais para BRIN)
    INSERT INTO logs_sensores (data_leitura, equipamento_id, voltagem)
    SELECT 
        generate_series('2024-01-01'::timestamp, '2024-12-31'::timestamp, '1 minute'::interval),
        (random() * 100)::int,
        random() * 220;
END $$;

UPDATE produtos
SET metadados = jsonb_build_object(
    'tags', 
    CASE (random() * 3)::int
        WHEN 0 THEN ARRAY['novo', 'promocao']
        WHEN 1 THEN ARRAY['premium', 'novo']
        WHEN 2 THEN ARRAY['promocao']
        ELSE ARRAY['importado', 'premium']
    END,
    'cor', (ARRAY['azul', 'vermelho', 'preto'])[floor(random() * 3 + 1)],
    'versao', metadados->>'versao'
);

-- 5. Analisar as tabelas para atualizar as estatísticas do otimizador
ANALYZE categorias;
ANALYZE produtos;
ANALYZE logs_sensores;
