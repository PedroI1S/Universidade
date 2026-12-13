# Resolução – Laboratório Prático: Governança, Consultas Avançadas e Índices

> Script executável: [scripts/02_lab_governanca_consultas_indices.js](scripts/02_lab_governanca_consultas_indices.js)
> Banco usado: `lab_governanca`. Testado no MongoDB 8; resultados abaixo são os reais.

---

## Governança (Schema Validation)

### 1, 2 e 3. `createCollection` + `$jsonSchema` + `required` + RegEx
```js
use lab_governanca

db.createCollection("clientes", {
  validator: {
    $jsonSchema: {
      bsonType: "object",                       // (2) tipo principal
      required: ["cpf", "nome", "email"],       // (2) campos obrigatórios
      properties: {
        nome:  { bsonType: "string", description: "O nome deve ser uma string" },
        cpf:   { bsonType: "string", pattern: "^[0-9]{11}$", description: "CPF: 11 dígitos" }, // (3)
        email: { bsonType: "string", pattern: "^.+@.+$",     description: "E-mail inválido" }  // (3)
      }
    }
  },
  validationLevel: "strict",   // padrão
  validationAction: "error"    // padrão
})
```

### 4. Teste de rejeição
```js
db.clientes.insertOne({ nome: "João", cpf: "123" })
```
Resultado (resumido):
```
MongoServerError: Document failed validation
  propertiesNotSatisfied: cpf -> pattern '^[0-9]{11}$', reason: 'regular expression did not match', consideredValue: '123'
  required -> missingProperties: [ 'email' ]
```

### 5. `collMod` – adicionar `telefone` obrigatório
```js
db.runCommand({
  collMod: "clientes",
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["cpf", "nome", "email", "telefone"],
      properties: {
        nome:     { bsonType: "string" },
        cpf:      { bsonType: "string", pattern: "^[0-9]{11}$" },
        email:    { bsonType: "string", pattern: "^.+@.+$" },
        telefone: { bsonType: "string", description: "Telefone obrigatório" }
      }
    }
  }
})
// { ok: 1 }
db.clientes.insertOne({ cpf: "98765432100", nome: "Sem Telefone", email: "x@email.com" })
// -> Document failed validation
```
> O `collMod` **substitui** o validador inteiro, por isso as regras antigas são repetidas.
> Documentos que já existiam não são apagados; a regra vale para novas escritas.

---

## Consultas avançadas

Massa de dados (6 produtos – ver script): Teclado Mecânico RGB Pro, Mouse Gamer Sem Fio, Notebook Gamer Pro, Monitor Ultrawide 29 (estoque `"25"` como string), Teclado Básico USB, Headset 7.1.

### 1. AND implícito + `$or`
```js
db.produtos.find({
  categoria: "perifericos",                                     // AND implícito
  $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ]   // bloco OR
})
// Mouse Gamer Sem Fio, Teclado Básico USB
```

### 2. `$nor`
```js
db.produtos.find({ $nor: [ { preco: { $gt: 1000 } }, { estoque: { $lt: 20 } } ] })
// Mouse Gamer Sem Fio, Teclado Básico USB
```

### 3. `$size`
```js
db.produtos.find({ tags: { $size: 2 } })
// Mouse Gamer Sem Fio, Monitor Ultrawide 29, Headset 7.1
```

### 4. `$elemMatch`
```js
db.produtos.find({ estoque_por_loja: { $elemMatch: { loja: "RJ", quantidade: { $gt: 10 } } } })
// Mouse Gamer Sem Fio (RJ: 80), Headset 7.1 (RJ: 18)
```
Sem `$elemMatch` (`{"estoque_por_loja.loja": "RJ", "estoque_por_loja.quantidade": {$gt: 10}}`) o **Monitor** também aparece — ele tem RJ com 10 e PR com 15, ou seja, as condições casaram em **elementos diferentes**. É exatamente o erro que o `$elemMatch` evita.

### 5. `$exists` e `$type`
```js
db.produtos.find({ preco_promocional: { $exists: false } })   // todos menos o Mouse
db.produtos.find({ estoque: { $type: "string" } })             // Monitor Ultrawide 29 (estoque: '25')
```

### 6. RegEx
```js
db.produtos.find({ nome: /^Teclado/ })
// Teclado Mecânico RGB Pro, Teclado Básico USB
```

---

## Indexação

(O script insere 5.000 clientes para que a diferença do `explain` fique visível.)

### 1. Análise de performance
```js
db.clientes.find({ email: "cliente4321@email.com" }).explain("executionStats")
```
| campo | valor |
|---|---|
| `stage` | **COLLSCAN** |
| `totalDocsExamined` | 5001 (a coleção inteira) |
| `executionTimeMillis` | ~6 ms |

### 2. Índice de campo único
```js
db.clientes.createIndex({ email: 1 })   // -> "email_1"
```
| campo | valor |
|---|---|
| `stage` | **FETCH → IXSCAN** |
| `totalKeysExamined` | 1 |
| `totalDocsExamined` | 1 |
| `executionTimeMillis` | ~2 ms |

### 3. Índice composto – Regra ESR
```js
db.produtos.createIndex({ categoria: 1, avaliacao: -1, preco: 1 })
//                         Equality      Sort          Range

// consulta atendida:
db.produtos.find({ categoria: "perifericos", preco: { $gt: 100, $lt: 500 } }).sort({ avaliacao: -1 })
```

### 4. Índice único
```js
db.clientes.dropIndex("email_1")                          // já existia um índice {email:1} não-único
db.clientes.createIndex({ email: 1 }, { unique: true })
db.clientes.insertOne({ cpf: "55555555555", nome: "Duplicado", email: "cliente1@email.com", telefone: "46" })
// E11000 duplicate key error collection: lab_governanca.clientes index: email_1 dup key: { email: "cliente1@email.com" }
```
> Por que o `dropIndex` antes? O MongoDB não permite dois índices com a **mesma chave** e opções diferentes (daria erro *"An existing index has the same name as the requested index"*). Em um banco novo, basta criar direto com `unique: true`.

### 5. Índice TTL
```js
db.sessoes_cache.insertOne({ usuario: "cli_1", token: "abc", dataCriacao: new Date() })
db.sessoes_cache.createIndex({ dataCriacao: 1 }, { expireAfterSeconds: 3600 })
```
O campo precisa ser do tipo `Date`. Um processo de fundo roda a cada ~60 s e remove docs com `dataCriacao + 3600 s < agora`.

### 6. Gerenciamento
```js
db.produtos.getIndexes()
// [ { key: { _id: 1 }, name: '_id_' },
//   { key: { categoria: 1, avaliacao: -1, preco: 1 }, name: 'categoria_1_avaliacao_-1_preco_1' } ]

db.produtos.dropIndex("categoria_1_avaliacao_-1_preco_1")          // pelo nome
// ou db.produtos.dropIndex({ categoria: 1, avaliacao: -1, preco: 1 }) // pela especificação
```
O índice `_id_` sempre existe e não pode ser removido.
