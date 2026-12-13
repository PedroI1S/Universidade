# Consultas PostgreSQL com Docker

Este projeto executa um PostgreSQL em um container Docker. Este README mostra
como iniciar o banco, abrir o terminal SQL e executar consultas nas tabelas.

## 1. Iniciar o banco

As configuracoes ficam no arquivo `.env`. Para iniciar o container:

```bash
docker compose up -d
```

Verifique se o servico esta funcionando:

```bash
docker compose ps
```

Configuracao padrao:

| Parametro | Valor |
| --- | --- |
| Banco | `disciplina` |
| Usuario | `disciplina` |
| Senha | `disciplina_dev` |
| Host | `localhost` |
| Porta externa | `5433` |
| Porta interna | `5432` |

## 2. Abrir o terminal do PostgreSQL

Como o PostgreSQL esta dentro do Docker, execute:

```bash
docker exec -it disciplina-postgres psql -U disciplina -d disciplina
```

Depois desse comando, aparecera um prompt parecido com:

```text
disciplina=#
```

Os comandos SQL devem terminar com `;`. Para sair do `psql`, use:

```sql
\q
```

## 3. Comandos uteis do `psql`

Estes comandos comecam com barra invertida e sao comandos do `psql`, nao SQL:

```sql
-- Listar bancos de dados
\l

-- Listar tabelas do banco atual
\dt

-- Mostrar a estrutura de uma tabela
\d students

-- Mostrar a estrutura com mais detalhes
\d+ documents

-- Listar schemas
\dn

-- Limpar a tela
\! clear
```

## 4. Consultas basicas

Listar todas as linhas:

```sql
SELECT *
FROM servidores;
```

Selecionar colunas especificas:

```sql
SELECT id, nome
FROM servidores;
```

Limitar resultados:

```sql
SELECT *
FROM servidores
LIMIT 10;
```

Filtrar e ordenar:

```sql
SELECT *
FROM servidores
WHERE id = 1
ORDER BY id DESC;
```

Contar linhas:

```sql
SELECT COUNT(*) AS total_servidores
FROM servidores;
```

Verificar se uma tabela possui registros:

```sql
SELECT EXISTS (
    SELECT 1
    FROM servidores
) AS possui_registros;
```

## 5. Consultar as tabelas atuais

As tabelas da aplicacao atualmente sao:

```text
public.servidores
public.logs_eventos
public.personagens
```

Contar os registros de cada tabela:

```sql
SELECT 'servidores' AS tabela, COUNT(*) AS total
FROM servidores
UNION ALL
SELECT 'logs_eventos', COUNT(*)
FROM logs_eventos
UNION ALL
SELECT 'personagens', COUNT(*)
FROM personagens;
```

Consultar cada tabela:

```sql
SELECT * FROM servidores;
SELECT * FROM logs_eventos;
SELECT * FROM personagens;
```

Listar automaticamente as tabelas de usuario:

```sql
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_type = 'BASE TABLE'
  AND table_schema NOT IN ('pg_catalog', 'information_schema')
ORDER BY table_schema, table_name;
```

## 6. Executar uma query sem entrar no `psql`

Executar uma consulta diretamente no terminal:

```bash
docker exec disciplina-postgres \
  psql -U disciplina -d disciplina \
  -c "SELECT * FROM servidores;"
```

Exibir apenas o resultado, sem cabecalho:

```bash
docker exec disciplina-postgres \
  psql -U disciplina -d disciplina \
  -Atc "SELECT COUNT(*) FROM servidores;"
```

Executar um arquivo SQL:

```bash
docker exec -i disciplina-postgres \
  psql -U disciplina -d disciplina < atividade1.sql
```

## 7. Exemplos de alteracao de dados

Inserir:

```sql
INSERT INTO servidores (nome, tags_compatibilidade)
VALUES ('Servidor de teste', ARRAY['DDR5', 'NVMe']);
```

Atualizar:

```sql
UPDATE servidores
SET nome = 'Servidor atualizado'
WHERE id = 1;
```

Excluir:

```sql
DELETE FROM servidores
WHERE id = 1;
```

Sempre use `WHERE` em `UPDATE` e `DELETE` quando nao quiser alterar ou excluir
todas as linhas.

## 8. Usar transacoes

Uma transacao permite testar uma alteracao antes de confirma-la:

```sql
BEGIN;

UPDATE servidores
SET nome = 'Teste temporario'
WHERE id = 1;

SELECT *
FROM servidores
WHERE id = 1;

-- Confirmar:
COMMIT;

-- Ou desfazer:
-- ROLLBACK;
```

## 9. Conectar usando uma ferramenta grafica

Em DBeaver, pgAdmin ou outra ferramenta PostgreSQL, crie uma conexao com:

```text
Host: localhost
Porta: 5433
Banco: disciplina
Usuario: disciplina
Senha: disciplina_dev
```

Depois, abra o editor SQL e execute as mesmas consultas deste README.

## 10. Parar o banco

Parar os containers sem apagar os dados:

```bash
docker compose down
```

Os dados ficam no volume Docker `postgres_data`. Para parar e apagar tambem o
volume, removendo todos os dados:

```bash
docker compose down -v
```

Use `docker compose down -v` somente quando quiser recriar o banco do zero.

---

Total de arquivos de programacao neste ramo: 11

## Subpastas

- AtividadeDeIndexacao: 2 arquivo(s) de programacao (indices no PostgreSQL)
- Documentos de aula: 0 arquivo(s) de programacao
- DynamoDB_seminario: 2 arquivo(s) de programacao (seminario e demo do DynamoDB)
- MongoDB: 3 arquivo(s) de programacao (slides, laboratorios e resolucoes)
- P1: 2 arquivo(s) de programacao (avaliacao de indices no PostgreSQL)
- P2: 2 arquivo(s) de programacao (avaliacao de MongoDB)

## O que cada codigo faz

- AtividadeDeIndexacao/CreateTable.sql: cria as tabelas usadas na atividade de indexacao.
- AtividadeDeIndexacao/-- 1.sql: resolucao da atividade, com indices e EXPLAIN ANALYZE.
- DynamoDB_seminario/demo.py: demonstracao do DynamoDB local com boto3.
- DynamoDB_seminario/slides.html: slides do seminario.
- MongoDB/Resolucoes/scripts/01_lista_crud.js: resolucao da lista de CRUD.
- MongoDB/Resolucoes/scripts/02_lab_governanca_consultas_indices.js: laboratorio de governanca, consultas avancadas e indices.
- MongoDB/Resolucoes/scripts/03_lab_mongodb_consultas_indices_agregacoes.js: laboratorio de consultas, indices, agregacoes e juncoes.
- P1/Database.sql: cria o banco usado na P1.
- P1/P1.sql: resolucao da P1.
- P2/Database.mongodb.js: resolucao da P2.
- P2/P2.sql: arquivo vazio.
