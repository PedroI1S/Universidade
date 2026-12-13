# Guia de Funções e Operadores do MongoDB (conforme as aulas)

Resumo de **todos os comandos, métodos e operadores apresentados nos slides** (aulas 1 a 8), organizados por assunto. Cada item traz o que faz e um exemplo curto.

Sumário
1. [Conceitos (aulas 1 e 2)](#1-conceitos-aulas-1-e-2)
2. [mongosh – navegação (aula 3)](#2-mongosh--navegação-aula-3)
3. [Create – inserção (aula 3)](#3-create--inserção-aula-3)
4. [Read – consulta (aula 3)](#4-read--consulta-aula-3)
5. [Operadores de comparação e de conjunto](#5-operadores-de-comparação-e-de-conjunto)
6. [Operadores lógicos (aula 4)](#6-operadores-lógicos-aula-4)
7. [Documentos aninhados e arrays (aula 4)](#7-documentos-aninhados-e-arrays-aula-4)
8. [Existência, tipo e RegEx (aula 4)](#8-existência-tipo-e-regex-aula-4)
9. [Update – atualização (aula 3)](#9-update--atualização-aula-3)
10. [Operadores de atualização de arrays (aula 3)](#10-operadores-de-atualização-de-arrays-aula-3)
11. [Delete – remoção (aula 3)](#11-delete--remoção-aula-3)
12. [Governança – Schema Validation (aula 3.1)](#12-governança--schema-validation-aula-31)
13. [Índices e performance (aula 4)](#13-índices-e-performance-aula-4)
14. [Aggregation Framework (aulas 5 e 6)](#14-aggregation-framework-aulas-5-e-6)
15. [Modelagem: embutir × referenciar (aula 6)](#15-modelagem-embutir--referenciar-aula-6)
16. [Transações e concorrência (aula 7)](#16-transações-e-concorrência-aula-7)
17. [MongoDB Atlas e drivers (aula 8)](#17-mongodb-atlas-e-drivers-aula-8)
18. [Pegadinhas mais comuns](#18-pegadinhas-mais-comuns)

---

## 1. Conceitos (aulas 1 e 2)

| Conceito | Significado |
|---|---|
| **NoSQL** | "Not Only SQL": bancos não relacionais, com esquema flexível, escala horizontal e alta performance. |
| **Escala vertical × horizontal** | Vertical = máquina maior (cara, com limite). Horizontal = mais máquinas (modelo NoSQL). |
| **Schema-on-Write × Schema-on-Read** | Relacional define a estrutura antes de gravar; NoSQL deixa a aplicação interpretar ao ler. |
| **Teorema CAP** | Num sistema distribuído só se garantem 2 de 3: Consistência, Disponibilidade, Tolerância a Partição. Como P é obrigatório, escolhe-se CP ou AP. MongoDB tende a **CP**; Cassandra/DynamoDB a **AP**. |
| **4 famílias NoSQL** | Documentos (MongoDB), Chave-Valor (Redis), Colunar (Cassandra/HBase), Grafos (Neo4j). |
| **Hierarquia** | Instância → **Banco** → **Coleção** (≈ tabela) → **Documento** (≈ linha) → pares **campo: valor**. |
| **Documento** | Estrutura tipo JSON; pode ter subdocumentos e arrays; documentos da mesma coleção podem ter campos diferentes. Limite de **16 MB**. |
| **BSON** | JSON binário usado para armazenar e trafegar. Mais rápido de percorrer e com mais tipos: `int32`, `int64/Long`, `double`, `Decimal128`, `Date`, `ObjectId`, `BinData`, `Timestamp`, `RegEx`, `MinKey/MaxKey`. |
| **`_id`** | Chave primária obrigatória, única e indexada. Se omitida, vira um `ObjectId` (12 bytes = 4 timestamp + 5 aleatório + 3 contador). Pode ser customizado (CPF, e-mail…), mas não pode ser array. |
| **`bsondump`** | Ferramenta de linha de comando que converte arquivos BSON para JSON legível. |

---

## 2. mongosh – navegação (aula 3)

| Comando | O que faz |
|---|---|
| `mongosh` | Abre o shell (ambiente JavaScript/Node.js). |
| `show dbs` / `show databases` | Lista os bancos (bancos vazios não aparecem). |
| `use <banco>` | Troca o contexto; o banco é criado de fato no primeiro insert. |
| `db` | Mostra o banco atual. |
| `show collections` | Lista as coleções do banco atual. |
| `db.<colecao>` | Referência à coleção; é criada implicitamente no primeiro insert. |
| `db.dropDatabase()` | Apaga o banco atual inteiro. |
| **MongoDB Compass** | Interface gráfica oficial para visualizar dados, criar índices e ver performance. |

---

## 3. Create – inserção (aula 3)

| Método | O que faz | Exemplo |
|---|---|---|
| `insertOne(doc)` | Insere 1 documento. Retorna `acknowledged` e `insertedId`. | `db.produtos.insertOne({ nome: "Mouse", preco: 129.9 })` |
| `insertMany([docs])` | Insere vários documentos em **uma única ida ao banco** (mais rápido que vários `insertOne`). Retorna `insertedIds`. | `db.produtos.insertMany([{...}, {...}])` |
| `_id` customizado | Define a chave primária manualmente. Repetir o valor gera erro **E11000**. | `db.usuarios.insertOne({ _id: "joao@email.com", nome: "João" })` |

---

## 4. Read – consulta (aula 3)

| Método | O que faz | Exemplo |
|---|---|---|
| `find(filtro, projecao)` | Retorna um **cursor** com todos os documentos que batem com o filtro. | `db.produtos.find({ categoria: "perifericos" })` |
| `find({})` | Filtro vazio → todos os documentos. | `db.produtos.find({})` |
| `findOne(filtro, projecao)` | Retorna **o primeiro** documento (ou `null`), não um cursor. | `db.produtos.findOne({ categoria: "eletronicos" })` |
| **Projeção** `{campo: 1}` | Inclui só os campos listados (o `_id` vem por padrão). | `db.produtos.find({}, { nome: 1, preco: 1 })` |
| **Projeção** `{campo: 0}` | Exclui os campos listados. Não misture 1 e 0 (exceto `_id: 0`). | `db.produtos.find({}, { estoque: 0, tags: 0 })` |
| `countDocuments(filtro)` | Contagem **exata** dos documentos que batem com o filtro. | `db.produtos.countDocuments({ preco: { $gt: 500 } })` |
| `estimatedDocumentCount()` | Total da coleção via metadados; muito rápido, sem filtro, pode não ser 100% preciso. | `db.produtos.estimatedDocumentCount()` |
| `.sort({campo: 1/-1})` | Ordena o cursor (1 = crescente, -1 = decrescente). | `.find().sort({ preco: -1 })` |
| `.limit(n)` | Limita a quantidade de resultados. | `.find().limit(5)` |
| `.pretty()` | Formata a saída (shell legado; no mongosh já é formatado). | `.find().pretty()` |
| `.explain("executionStats")` | Mostra como a consulta foi executada (ver seção 13). | `.find({ email: "x" }).explain("executionStats")` |

---

## 5. Operadores de comparação e de conjunto

Sintaxe: `{ campo: { $operador: valor } }`

| Operador | Significado | Exemplo |
|---|---|---|
| `$eq` | igual (normalmente implícito: `{campo: valor}`) | `{ estoque: { $eq: 35 } }` |
| `$ne` | diferente (também retorna quem não tem o campo) | `{ categoria: { $ne: "eletronicos" } }` |
| `$gt` | maior que | `{ preco: { $gt: 500 } }` |
| `$gte` | maior ou igual | `{ idade: { $gte: 25 } }` |
| `$lt` | menor que | `{ estoque: { $lt: 50 } }` |
| `$lte` | menor ou igual | `{ estoque: { $lte: 35 } }` |
| `$in` | valor está na lista | `{ categoria: { $in: ["perifericos", "monitores"] } }` |
| `$nin` | valor não está na lista | `{ categoria: { $nin: ["eletronicos", "monitores"] } }` |
| intervalo | dois operadores no mesmo campo | `{ preco: { $gt: 100, $lt: 500 } }` |

---

## 6. Operadores lógicos (aula 4)

| Operador | O que faz | Exemplo |
|---|---|---|
| AND implícito | Várias condições no mesmo filtro = todas devem valer. | `{ categoria: "eletronicos", estoque: { $gt: 10 } }` |
| `$and` | AND explícito; necessário para combinar blocos ou repetir o mesmo campo/operador. | `{ $and: [ { preco: { $gt: 100 } }, { preco: { $lt: 500 } } ] }` |
| `$or` | Pelo menos uma condição deve valer. | `{ $or: [ { estoque: { $lt: 20 } }, { preco: { $gt: 1000 } } ] }` |
| `$not` | Inverte **um operador** de um campo. | `{ preco: { $not: { $gt: 1000 } } }` |
| `$nor` | Nenhuma das condições pode valer (oposto do `$or`). | `{ $nor: [ { preco: { $gt: 1000 } }, { estoque: { $lt: 20 } } ] }` |
| AND + OR | Combinação. | `{ categoria: "perifericos", $or: [ {estoque: {$gt: 100}}, {preco: {$lt: 200}} ] }` |

> Pegadinha: `{ preco: {$gt: 100}, preco: {$lt: 500} }` está **errado** — a segunda chave sobrescreve a primeira.

---

## 7. Documentos aninhados e arrays (aula 4)

| Recurso | O que faz | Exemplo |
|---|---|---|
| **Notação de ponto** | Acessa campos de subdocumentos (sempre entre aspas). | `{ "endereco.estado": "PR" }` |
| Igualdade em array | Verifica se **algum** elemento do array é igual ao valor. | `{ tags: "gamer" }` |
| `$all` | O array contém **todos** os valores (qualquer ordem). | `{ tags: { $all: ["gamer", "rgb"] } }` |
| `$size` | O array tem exatamente N elementos. | `{ tags: { $size: 2 } }` |
| `$elemMatch` | Todas as condições valem para o **mesmo elemento** do array. | `{ estoque_por_loja: { $elemMatch: { loja: "RJ", quantidade: { $gt: 10 } } } }` |

> Sem `$elemMatch`, `{ "estoque_por_loja.loja": "RJ", "estoque_por_loja.quantidade": {$gt: 10} }` pode casar cada condição em um elemento diferente.

---

## 8. Existência, tipo e RegEx (aula 4)

| Operador | O que faz | Exemplo |
|---|---|---|
| `$exists: true/false` | Documento tem (ou não) o campo. | `{ preco_promocional: { $exists: false } }` |
| `$type` | Campo é de um tipo BSON específico — útil para achar inconsistências. Tipos: `"double"`, `"string"`, `"object"`, `"array"`, `"bool"`, `"date"`, `"int"`, `"long"`, `"decimal"`. | `{ estoque: { $type: "string" } }` |
| `/padrão/opções` | Expressão regular (equivalente turbinado do `LIKE`). | `{ nome: /^Teclado/ }` |
| `$regex` + `$options` | Mesma coisa em forma de operador (útil em código). | `{ nome: { $regex: "gamer", $options: "i" } }` |
| `^` / `$` | Início / fim da string. | `/^Teclado/`, `/Pro$/` |
| opção `i` | Ignora maiúsculas/minúsculas. | `/gamer/i` |
| opção `s` | Faz o `.` casar também com quebra de linha. | `/a.b/s` |

> RegEx que não começa com `^` não aproveita bem o índice e tende a virar COLLSCAN.

---

## 9. Update – atualização (aula 3)

Forma geral: `db.colecao.updateOne|updateMany(<filtro>, <atualização>, <opções>)`
Retorno: `matchedCount` (encontrados), `modifiedCount` (alterados), `upsertedId/upsertedCount`.

| Método / operador | O que faz | Exemplo |
|---|---|---|
| `updateOne` | Altera **o primeiro** documento que bate com o filtro. | `db.produtos.updateOne({ nome: "X" }, { $set: { preco: 10 } })` |
| `updateMany` | Altera **todos** os que batem. | `db.produtos.updateMany({ categoria: "perifericos" }, { $mul: { preco: 0.9 } })` |
| `replaceOne` | **Substitui** o documento inteiro (mantém só o `_id`). | `db.produtos.replaceOne({ nome: "X" }, { nome: "X", preco: 10 })` |
| `$set` | Altera o valor ou cria o campo. | `{ $set: { preco: 7899.99, ultima_modificacao: new Date() } }` |
| `$inc` | Soma (ou subtrai, com negativo) a um número. | `{ $inc: { estoque: -5 } }` |
| `$mul` | Multiplica o valor do campo. | `{ $mul: { preco: 0.90 } }` |
| `$unset` | Remove o campo (o valor passado não importa). | `{ $unset: { promocao_antiga: "" } }` |
| `$rename` | Renomeia o campo. | `{ $rename: { tags: "palavras_chave" } }` |
| `{ upsert: true }` | Se não encontrar, **insere** um novo documento (filtro + atualização). | `updateOne({ pagina: "/contato" }, { $inc: { visitas: 1 } }, { upsert: true })` |

> ⚠️ Passar um documento **sem operador** (`updateOne(f, { estoque: 130 })`) é perigoso — o mongosh atual recusa com erro e versões antigas substituíam o documento inteiro. Use `$set` para alterar e `replaceOne` para substituir.

---

## 10. Operadores de atualização de arrays (aula 3)

| Operador | O que faz | Exemplo |
|---|---|---|
| `$push` | Adiciona um elemento ao **final** do array (permite duplicados). | `{ $push: { tags: "bluetooth" } }` |
| `$push` + `$each` | Adiciona vários elementos de uma vez. | `{ $push: { tags: { $each: ["html", "css"] } } }` |
| `$addToSet` | Adiciona **só se ainda não existir** (sem duplicatas). Aceita `$each`. | `{ $addToSet: { tags: "gamer" } }` |
| `$pull` | Remove **todas** as ocorrências de um valor ou que atendam a uma condição. | `{ $pull: { tags: "sem-fio" } }` / `{ $pull: { notas: { $lt: 5 } } }` |
| `$pop: 1` | Remove o **último** elemento. | `{ $pop: { tags: 1 } }` |
| `$pop: -1` | Remove o **primeiro** elemento (útil para filas). | `{ $pop: { eventos: -1 } }` |
| Posicional `$` | Atualiza o elemento que casou no filtro. | `updateOne({ _id: 1, "comentarios.id_comentario": 20 }, { $set: { "comentarios.$.texto": "Novo" } })` |

---

## 11. Delete – remoção (aula 3)

| Método | O que faz | Exemplo |
|---|---|---|
| `deleteOne(filtro)` | Remove **o primeiro** documento que bate. Retorna `deletedCount`. | `db.produtos.deleteOne({ nome: "Mouse Sem Fio" })` |
| `deleteMany(filtro)` | Remove **todos** os que batem. Teste o filtro antes com `find`/`countDocuments`. | `db.produtos.deleteMany({ estoque: 0 })` |
| `deleteMany({})` | Apaga todos os documentos; a **coleção e os índices continuam**. | `db.produtos.deleteMany({})` |
| `drop()` | Apaga a **coleção inteira**, incluindo índices. Sem confirmação. | `db.produtos.drop()` |

---

## 12. Governança – Schema Validation (aula 3.1)

MongoDB é *schema-flexible*, não "sem regras". O validador funciona como contrato entre aplicação e banco.

| Recurso | O que faz | Exemplo |
|---|---|---|
| `db.createCollection(nome, { validator })` | Cria a coleção já com regras de validação. | ver abaixo |
| `$jsonSchema` | Operador que recebe as regras no padrão JSON Schema. | `validator: { $jsonSchema: {...} }` |
| `bsonType` | Tipo exigido (`"object"`, `"string"`, `"int"`, `"date"`…). | `bsonType: "object"` |
| `required` | Lista de campos obrigatórios. | `required: ["cpf", "nome", "email"]` |
| `properties` | Regras por campo. | `properties: { cpf: {...} }` |
| `pattern` | RegEx que o valor deve seguir. | `pattern: "^[0-9]{11}$"` |
| `description` | Mensagem que aparece no erro. | `description: "E-mail inválido"` |
| `validationLevel` | `strict` (padrão, valida tudo) ou `moderate` (só docs que já eram válidos). | `validationLevel: "moderate"` |
| `validationAction` | `error` (padrão, rejeita) ou `warn` (aceita e só registra no log). | `validationAction: "warn"` |
| `db.runCommand({ collMod })` | Altera o validador de uma coleção existente (substitui o validador inteiro). | `db.runCommand({ collMod: "clientes", validator: {...} })` |
| Erro | `Document failed validation`, com detalhes do campo que falhou. | — |

```js
db.createCollection("clientes", {
  validator: { $jsonSchema: {
    bsonType: "object",
    required: ["cpf", "nome", "email"],
    properties: {
      nome:  { bsonType: "string" },
      cpf:   { bsonType: "string", pattern: "^[0-9]{11}$" },
      email: { bsonType: "string", pattern: "^.+@.+$" }
    }
  } }
})
```

---

## 13. Índices e performance (aula 4)

Índice = estrutura ordenada (B-Tree) com o valor do campo + ponteiro para o documento. Acelera leitura; custa escrita e espaço.

### Diagnóstico
| Item do `explain("executionStats")` | Significado |
|---|---|
| `stage: "COLLSCAN"` | Varreu a coleção inteira (alerta vermelho). |
| `stage: "IXSCAN"` | Usou índice. Normalmente aparece `FETCH` (busca o documento) com `IXSCAN` dentro. No MongoDB 8, igualdade em índice único pode aparecer como `EXPRESS_IXSCAN`. |
| `totalKeysExamined` | Chaves do índice lidas. |
| `totalDocsExamined` | Documentos lidos (no COLLSCAN = total da coleção). |
| `executionTimeMillis` | Tempo de execução. |

### Criação e tipos
| Comando / tipo | O que faz | Exemplo |
|---|---|---|
| `createIndex({campo: 1/-1})` | **Campo único**. 1 = crescente, -1 = decrescente (direção importa para `sort`). Nome gerado: `campo_1`. | `db.usuarios.createIndex({ email: 1 })` |
| **Composto** | Vários campos em um índice; a ordem importa. | `db.produtos.createIndex({ categoria: 1, preco: -1 })` |
| **Regra do Prefixo** | Um índice `{a, b, c}` serve para consultas em `a`, `a+b`, `a+b+c`; **não** serve para `b` ou `c` sozinhos. | — |
| **Regra ESR** | Ordem ideal dos campos: **E**quality (igualdade) → **S**ort (ordenação) → **R**ange (intervalo). | `createIndex({ categoria: 1, avaliacao: -1, preco: 1 })` |
| **Multichave** | Criado automaticamente quando o campo é array: uma chave por elemento. | `db.produtos.createIndex({ tags: 1 })` |
| **Único** `{ unique: true }` | Impede valores repetidos → erro **E11000**. Pode ser composto. | `createIndex({ email: 1 }, { unique: true })` |
| **Parcial** `partialFilterExpression` | Indexa só os docs que atendem ao filtro (menor e mais barato de manter). | `createIndex({ email: 1 }, { partialFilterExpression: { status: "ativo" } })` |
| **TTL** `expireAfterSeconds` | Apaga docs automaticamente após N segundos; campo precisa ser `Date`; verificação a cada ~1 min. | `createIndex({ dataCriacao: 1 }, { expireAfterSeconds: 3600 })` |
| **Texto** `"text"` | Busca full-text (tokens, stop words, stemming). Consultado com `$text`/`$search`. | `createIndex({ titulo: "text", descricao: "text" })` → `find({ $text: { $search: "banco de dados" } })` |
| **Geoespacial** | Consultas por localização ("a menos de 5 km"). | `createIndex({ local: "2dsphere" })` |

### Gerenciamento
| Comando | O que faz |
|---|---|
| `getIndexes()` | Lista os índices (sempre existe o `_id_`, que não pode ser removido). |
| `dropIndex("nome")` | Remove um índice pelo nome (forma preferida). |
| `dropIndex({ campo: 1 })` | Remove pela especificação. |
| `dropIndexes()` | Remove todos, exceto o `_id_`. |

> Regra de ouro: indexe campos usados com frequência em filtros, `sort` e `$match`/`$group`; não indexe o que quase nunca é buscado.

---

## 14. Aggregation Framework (aulas 5 e 6)

`db.colecao.aggregate([ {estágio1}, {estágio2}, ... ])` — pipeline: a saída de um estágio é a entrada do próximo; **a ordem importa**.

### Estágios
| Estágio | O que faz | Exemplo |
|---|---|---|
| `$match` | Filtra (mesma sintaxe do `find`). Coloque **o mais cedo possível** para usar índices. | `{ $match: { status: "entregue" } }` |
| `$group` | Agrupa pelo `_id` e aplica acumuladores. `_id: "$campo"` agrupa por campo; `_id: null` agrupa tudo. | `{ $group: { _id: "$categoria", media: { $avg: "$preco" } } }` |
| `$project` | Remodela: inclui (1), exclui (0), renomeia (`novo: "$antigo"`) e cria campos calculados. | `{ $project: { _id: 0, categoria: "$_id", media: 1 } }` |
| `$sort` | Ordena (1/-1) pelos campos **como estão naquele estágio**. | `{ $sort: { media_de_preco: -1 } }` |
| `$limit` | Deixa passar só os N primeiros (Top-N, geralmente após `$sort`). | `{ $limit: 2 }` |
| `$skip` | Pula N documentos (paginação: `skip = (pagina-1) * tamanho`). Lento com N muito grande. | `{ $skip: 10 }, { $limit: 10 }` |
| `$unwind` | "Explode" um array: um documento por elemento. | `{ $unwind: "$notas" }` |
| `$lookup` | Junção (*left outer join*) com outra coleção do mesmo banco. Resultado é **sempre um array**. | ver abaixo |
| `$out` | Grava o resultado numa coleção, **substituindo-a**. Deve ser o último estágio. | `{ $out: "resumo_avaliacoes" }` |
| `$merge` | Grava **mesclando** com a coleção destino (atualiza/insere). Ideal para cargas incrementais. | `{ $merge: { into: "resumo", on: "_id", whenMatched: "replace", whenNotMatched: "insert" } }` |

### Acumuladores (dentro do `$group`)
| Acumulador | O que faz | Exemplo |
|---|---|---|
| `$sum` | Soma valores; `{ $sum: 1 }` conta documentos. | `total: { $sum: "$valor_total" }` |
| `$avg` | Média. | `media: { $avg: "$preco" }` |
| `$min` / `$max` | Menor / maior valor. | `maior: { $max: "$preco" }` |
| `$push` | Cria array com todos os valores do grupo. | `nomes: { $push: "$nome" }` |
| `$addToSet` | Cria array só com valores únicos. | `categorias: { $addToSet: "$categoria" }` |

### Expressões usadas nas aulas
| Expressão | O que faz | Exemplo |
|---|---|---|
| `"$campo"` | Referência ao valor de um campo. | `"$preco"` |
| `$multiply` | Multiplica valores. | `{ $multiply: ["$preco", 1.10] }` |

### `$lookup` + `$unwind`
```js
db.pedidos.aggregate([
  { $lookup: {
      from: "clientes",          // coleção estrangeira
      localField: "cliente_id",  // campo no documento atual
      foreignField: "_id",       // campo correspondente na outra coleção
      as: "dados_do_cliente"     // nome do array resultante
  } },
  { $unwind: "$dados_do_cliente" }   // array -> objeto
])
```

---

## 15. Modelagem: embutir × referenciar (aula 6)

> "Data that is used together, should be stored together."

| Relação | Estratégia | Por quê | Exemplo |
|---|---|---|---|
| **Um para poucos** | **Embutir** (subdocumento/array) | 1 leitura traz tudo; update atômico; longe dos 16 MB. | Endereços de um usuário |
| **Um para muitos** (centenas/milhares) | **Referenciar** com array de IDs no pai | Documento pai não incha; filhos consultáveis de forma independente; junta com `$lookup`. | Peças de um carro |
| **Um para milhões** | **Referência reversa** (ID do pai no filho) | Array de IDs estouraria 16 MB; escala sem limite. | Logs de um servidor/sensor |

| | Embutir | Referenciar |
|---|---|---|
| Vantagens | Performance de leitura, atomicidade | Sem duplicação, documentos menores, volumes grandes |
| Desvantagens | Limite 16 MB, possível duplicação | Várias consultas ou `$lookup` (custo) |

---

## 16. Transações e concorrência (aula 7)

| Conceito / comando | O que faz |
|---|---|
| **Atomicidade em documento único** | Toda operação em 1 documento é atômica por padrão. |
| **ACID** | Atomicidade, Consistência, Isolamento, Durabilidade. Transações multi-documento desde o MongoDB 4.0. |
| Requisito | Replica Set ou Sharded Cluster + sessões. Têm custo: prefira modelar para operar em 1 documento. |
| `db.getMongo().startSession()` | Cria a sessão. |
| `session.startTransaction()` | Inicia a transação. |
| `{ session }` | Passado em cada operação que faz parte da transação. |
| `session.commitTransaction()` | Confirma tudo. |
| `session.abortTransaction()` | Desfaz tudo (rollback). Usar no `catch`. |
| **Bloqueio otimista / WriteConflict** | Se duas transações alteram o mesmo documento, a primeira vence; a segunda recebe `WriteConflict` (label `TransientTransactionError` → tentar de novo). |
| **Write Concern** `w: 1` | Primary grava e responde (rápido, pode perder dado se cair antes de replicar). |
| `w: "majority"` | Responde após a maioria dos nós confirmar (padrão para produção). |
| `j: true` | Garante escrita no journal (disco). |
| **Read Concern** `local` | Dado mais recente do nó conectado (pode sofrer rollback). |
| `majority` | Só dados confirmados pela maioria. |
| `snapshot` | "Foto" consistente usada dentro de transações. |
| `linearizable` | Consistência máxima (financeiro/inventário). |
| Onde configurar | Connection string (`?w=majority&readConcernLevel=majority`), driver/coleção, ou por operação (`insertOne(doc, { writeConcern: { w: "majority", j: true } })`). |

```js
const session = db.getMongo().startSession();
const contas = session.getDatabase("banco").contas;
session.startTransaction();
try {
  contas.updateOne({ nome: "João" },  { $inc: { saldo: -100 } });
  contas.updateOne({ nome: "Maria" }, { $inc: { saldo:  100 } });
  session.commitTransaction();
} catch (e) {
  session.abortTransaction();
}
```

---

## 17. MongoDB Atlas e drivers (aula 8)

| Item | Descrição |
|---|---|
| **Atlas** | MongoDB como serviço na nuvem (AWS, GCP, Azure). Tier gratuito **M0**. |
| Recursos | Escalabilidade automática, criptografia, 2FA, lista de IPs permitidos, backups com *Point-in-Time Recovery*, **Charts** (dashboards). |
| Provisionar | Criar conta → escolher provedor/região → criar usuário do banco → liberar IP → copiar a connection string. |
| **Connection string** | `mongodb+srv://<usuario>:<senha>@cluster0.xxxxx.mongodb.net/meuBanco?retryWrites=true&w=majority` — guarde em variável de ambiente (`.env`), nunca no código. |
| **Drivers** | Node.js (`npm install mongodb`), Python (`pip install pymongo`), Java, C#, Go, PHP, Rust… Fazem a serialização BSON e o *connection pooling*. |
| `MongoClient(uri)` / `client.connect()` / `client.db()` / `db.collection()` / `client.close()` | Fluxo básico no driver Node.js. |
| Próximos passos | Sharding, Atlas Search (busca vetorial), MongoDB University. |

---

## 18. Pegadinhas mais comuns

1. `find()` retorna **cursor**; `findOne()` retorna **documento** ou `null`.
2. Projeção não mistura `1` e `0` (exceto `_id: 0`); o `_id` vem sempre por padrão.
3. Update sem operador (`$set`…) não é update — use `replaceOne` se quiser substituir.
4. `updateOne`/`deleteOne` afetam **só o primeiro** documento encontrado.
5. `$addToSet` não duplica; `$push` duplica.
6. `$pop: 1` = último; `$pop: -1` = primeiro.
7. Duas condições no mesmo elemento de array → `$elemMatch`.
8. Mesma chave repetida no filtro → a última sobrescreve; use `$and` ou junte os operadores.
9. `deleteMany({})` mantém coleção e índices; `drop()` remove tudo.
10. Índice composto segue a **Regra do Prefixo**; monte na ordem **ESR**.
11. Já existe índice `{email: 1}` comum? Para torná-lo único é preciso `dropIndex` e recriar (senão: `IndexKeySpecsConflict`).
12. `$lookup` sempre devolve **array** → use `$unwind` para virar objeto.
13. `$out` sobrescreve a coleção; `$merge` mescla.
14. `$match` no início do pipeline = menos dados + uso de índices.
