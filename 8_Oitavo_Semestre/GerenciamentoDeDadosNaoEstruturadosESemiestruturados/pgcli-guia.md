# Guia pgcli

Cliente de terminal para PostgreSQL com autocomplete, syntax highlighting e histórico inteligente.

## Conexão

Banco deste projeto (container `disciplina-postgres`, porta host `5433`):

```
pgcli postgresql://disciplina:disciplina_dev@localhost:5433/disciplina
```

ou

```
pgcli -h localhost -p 5433 -U disciplina -d disciplina
```

Outras formas úteis:

```
pgcli                      # usa variáveis PG* do ambiente (PGHOST, PGUSER, etc.)
pgcli service_name          # usa uma conexão definida em ~/.pg_service.conf
```

## Uso básico

- `Tab` — autocompleta tabelas, colunas, comandos SQL (contextual).
- `Ctrl+D` — sai (em linha vazia).
- `\q` — sai.
- Setas ↑/↓ — navega histórico de comandos.
- `Ctrl+R` — busca reversa no histórico.

## Comandos de introspecção (iguais ao psql)

| Comando | Descrição |
|---|---|
| `\l` | lista bancos de dados |
| `\c nome_banco` | troca de banco |
| `\dt` | lista tabelas do schema atual |
| `\dt+` | lista tabelas com tamanho e descrição |
| `\d nome_tabela` | mostra estrutura da tabela (colunas, tipos, índices, FKs) |
| `\d+ nome_tabela` | estrutura detalhada (com storage e stats) |
| `\di` | lista índices |
| `\dv` | lista views |
| `\df` | lista funções |
| `\dn` | lista schemas |
| `\du` | lista usuários/roles |
| `\x` | ativa modo expandido (uma coluna por linha — ótimo pra tabelas largas) |
| `\x auto` | modo expandido automático quando a linha não cabe na tela |
| `\timing` | mostra tempo de execução de cada query |
| `\e` | abre a query atual no editor ($EDITOR) |
| `\i arquivo.sql` | executa um arquivo `.sql` |
| `\copy` | importa/exporta dados de/para CSV |

## Exportando resultado de uma query

```sql
\copy (SELECT * FROM minha_tabela) TO 'saida.csv' WITH CSV HEADER;
```

## Configuração (~/.config/pgcli/config)

Gerado automaticamente no primeiro uso. Ajustes úteis:

```ini
[main]
multi_line = False       # True para digitar queries em várias linhas antes de executar
vi = False                # True pra usar keybindings estilo vim
auto_expand = True        # equivalente ao \x auto sempre ligado
prompt = '\u@\h:\d> '     # personaliza o prompt (usuário@host:banco>)

[colors]
completion-menu = 'bg:#008888 #ffffff'
```

## Dicas rápidas

- Terminar comando com `;` — sem isso o pgcli assume que a query continua na próxima linha.
- `pgcli --help` — lista todas as flags (ex: `-U`, `-h`, `-p`, `-d`, `--prompt`).
- Alias útil no `.zshrc`:
  ```
  alias pgd="pgcli postgresql://disciplina:disciplina_dev@localhost:5433/disciplina"
  ```
