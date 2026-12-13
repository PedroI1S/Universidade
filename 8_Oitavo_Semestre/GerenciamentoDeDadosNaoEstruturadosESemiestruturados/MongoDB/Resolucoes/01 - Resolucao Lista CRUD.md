# Resolução – Lista de Exercícios Práticos: MongoDB – Fundamentos e CRUD

> Script executável: [scripts/01_lista_crud.js](scripts/01_lista_crud.js) → `mongosh --file scripts/01_lista_crud.js`
> Todas as respostas foram testadas no MongoDB 8 (mongosh). Os resultados mostrados abaixo são os reais.

---

## Parte 1 – Comandos Básicos

### 1. Navegação básica
```js
mongosh            // no terminal: abre o shell
show dbs           // lista os bancos de dados
use codeacademy    // troca para o banco codeacademy (criado no 1º insert)
db                 // mostra o banco atual -> codeacademy
```

### 2. Inserção única (`insertOne`)
```js
db.alunos.insertOne({
  nome: "Carlos Mendes",
  idade: 25,
  cidade: "São Paulo",
  curso_ativo: "JavaScript Básico"
})
// { acknowledged: true, insertedId: ObjectId('...') }
```
A coleção `alunos` é criada automaticamente no primeiro insert.

### 3. Inserção múltipla (`insertMany`)
```js
db.alunos.insertMany([
  { nome: "Ana Rosa",    idade: 22, cidade: "Curitiba",       tags: ["front-end", "design"] },
  { nome: "Bruno Silva", idade: 30, cidade: "Rio de Janeiro", tags: ["back-end", "node"] },
  { nome: "Camila Dias", idade: 28, cidade: "Belo Horizonte", tags: ["front-end", "react"] }
])
// { acknowledged: true, insertedIds: { '0': ObjectId(...), '1': ..., '2': ... } }
```

### 4. Chave primária customizada
```js
db.alunos.insertOne({ _id: "11122233344", nome: "Diego", idade: 35 })
// { acknowledged: true, insertedId: '11122233344' }
```
Se rodar de novo → erro **E11000 duplicate key** (o `_id` precisa ser único).

---

## Parte 2 – Read

### 5. Busca geral e simples
```js
db.alunos.find({})                     // ou db.alunos.find()
db.alunos.find({ nome: "Ana Rosa" })
```

### 6. Operadores de comparação
```js
db.alunos.find({ idade: { $gt: 25 } })              // Bruno (30), Camila (28), Diego (35)
db.alunos.find({ idade: { $lte: 28 } })             // Carlos (25), Ana (22), Camila (28)
db.alunos.find({ cidade: { $ne: "São Paulo" } })    // Ana, Bruno, Camila, Diego
```
> Observação: `$ne` também retorna documentos que **não têm** o campo (Diego não tem `cidade`).

### 7. Operadores lógicos e múltiplos valores
```js
db.alunos.find({ cidade: { $in: ["Curitiba", "Belo Horizonte"] } })   // Ana, Camila

db.alunos.find({
  $or: [ { idade: { $gt: 29 } }, { cidade: "São Paulo" } ]
})                                                                     // Carlos, Bruno, Diego
```

### 8. Projeção
```js
db.alunos.find({}, { nome: 1, cidade: 1 })            // _id vem por padrão
db.alunos.find({}, { nome: 1, cidade: 1, _id: 0 })    // oculta o _id
db.alunos.find({ nome: "Carlos Mendes" }, { idade: 0, curso_ativo: 0 })   // exclusão
// { _id: ObjectId(...), nome: 'Carlos Mendes', cidade: 'São Paulo' }
```
Regra: não misturar `1` e `0` na mesma projeção (exceção: `_id`).

### 9. `findOne` e contagem
```js
db.alunos.findOne({ tags: "front-end" })               // retorna a Ana Rosa (1º encontrado)
db.alunos.countDocuments({ idade: { $gt: 20 } })       // 5
```
`findOne` devolve **um documento** (ou `null`), não um cursor.

---

## Parte 3 – Update

### 10. Modificadores básicos
```js
db.alunos.updateOne({ nome: "Carlos Mendes" }, { $set:    { cidade: "Campinas" } })
db.alunos.updateOne({ nome: "Bruno Silva" },   { $inc:    { idade: 1 } })           // 30 -> 31
db.alunos.updateOne({ nome: "Carlos Mendes" }, { $unset:  { curso_ativo: "" } })
db.alunos.updateMany({},                       { $rename: { cidade: "localizacao" } })
// rename: matchedCount: 5, modifiedCount: 4  (Diego não tinha "cidade")
```

### 11. `updateMany`
```js
db.alunos.updateMany({ idade: { $gte: 25 } }, { $set: { status: "ativo" } })
// matchedCount: 4, modifiedCount: 4  (Carlos 25, Bruno 31, Camila 28, Diego 35)
```

### 12. Upsert
```js
db.alunos.updateOne(
  { nome: "Fernanda Lima" },
  { $set: { idade: 24 } },
  { upsert: true }
)
// matchedCount: 0, upsertedCount: 1 -> cria { nome: "Fernanda Lima", idade: 24 }
```

### 13. `$push`, `$addToSet`, `$each`
```js
db.alunos.updateOne({ nome: "Ana Rosa" }, { $push: { tags: "javascript" } })
// tags: ["front-end", "design", "javascript"]

db.alunos.updateOne({ nome: "Ana Rosa" }, { $addToSet: { tags: "front-end" } })
// matchedCount: 1, modifiedCount: 0  -> NÃO duplicou, "front-end" já existia

db.alunos.updateOne({ nome: "Bruno Silva" }, { $push: { tags: { $each: ["html", "css"] } } })
// tags: ["back-end", "node", "html", "css"]
```

### 14. `$pull`, `$pop` e posicional `$`
```js
db.alunos.updateOne({ nome: "Camila Dias" }, { $pull: { tags: "react" } })   // ["front-end"]
db.alunos.updateOne({ nome: "Ana Rosa" },    { $pop:  { tags: 1 } })         // remove "javascript" (último)
//                                                         -1 removeria o primeiro
```
Operador posicional (`cursos` precisa existir; no script ele é criado antes com `$set`):
```js
db.alunos.updateOne(
  { nome: "Bruno Silva", "cursos.nome": "MongoDB" },   // 1. localiza o elemento no filtro
  { $set: { "cursos.$.nota": 9 } }                     // 2. $ = posição encontrada
)
// cursos: [ { nome: 'Node', nota: 7 }, { nome: 'MongoDB', nota: 9 } ]
```

---

## Parte 4 – Delete

### 15. `deleteOne`
```js
db.alunos.deleteOne({ _id: "11122233344" })     // deletedCount: 1
```

### 16. `deleteMany`
```js
db.alunos.deleteMany({ localizacao: "Rio de Janeiro" })   // deletedCount: 1 (Bruno)
```
(Usa `localizacao` porque o campo foi renomeado no exercício 10.)

### 17. Limpando a casa
```js
db.alunos.deleteMany({})   // apaga TODOS os documentos; coleção e índices continuam
db.alunos.drop()           // apaga a coleção inteira (estrutura + índices) -> true
```

| | `deleteMany({})` | `drop()` |
|---|---|---|
| Documentos | removidos | removidos |
| Coleção | continua (vazia) | removida |
| Índices | mantidos | removidos |
