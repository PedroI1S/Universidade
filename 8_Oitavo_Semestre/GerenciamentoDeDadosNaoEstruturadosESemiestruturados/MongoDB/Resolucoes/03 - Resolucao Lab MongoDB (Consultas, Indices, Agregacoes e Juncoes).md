# Resolução – Laboratório MongoDB: Consultas Avançadas, Indexação, Agregações e Junções

> Script executável (inclui o script de carga do enunciado): [scripts/03_lab_mongodb_consultas_indices_agregacoes.js](scripts/03_lab_mongodb_consultas_indices_agregacoes.js)
> Banco: `ecommerce_pratica`. Testado no MongoDB 8; resultados abaixo são os reais.

---

## Consultas Avançadas

### 1. `$and` e `$or`
```js
db.produtos.find({
  categoria: "perifericos",
  $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ]
})
// prod_2 Mouse Gamer Sem Fio, prod_5 Teclado Básico USB
```
Mesma consulta com `$and` explícito:
```js
db.produtos.find({ $and: [
  { categoria: "perifericos" },
  { $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ] }
] })
```

### 2. `$nor`
```js
db.produtos.find({ $nor: [ { preco: { $gt: 1000 } }, { estoque: { $lt: 20 } } ] })
// prod_2 Mouse Gamer Sem Fio, prod_5 Teclado Básico USB
```

### 3. Notação de ponto
```js
db.clientes.find({ "endereco.estado": "PR" })
// Ana Silva (Pato Branco), Carla Souza (Curitiba)
```

### 4. `$all` e `$size`
```js
db.produtos.find({ tags: { $all: ["gamer", "rgb"] } })   // prod_1 Teclado Mecânico, prod_3 Notebook
db.produtos.find({ tags: { $size: 2 } })                  // prod_2 Mouse, prod_4 Monitor
```

### 5. `$elemMatch`
```js
db.produtos.find({ estoque_por_loja: { $elemMatch: { loja: "RJ", quantidade: { $gt: 10 } } } })
// prod_2 Mouse Gamer Sem Fio (RJ: 80)
```
O Monitor tem RJ = 10 (não é > 10), então não entra. Sem `$elemMatch` ele entraria, porque PR = 15 satisfaria a quantidade em **outro** elemento.

### 6. `$exists` e `$type`
```js
db.produtos.find({ preco_promocional: { $exists: false } })   // prod_1, prod_3, prod_4, prod_5
db.produtos.find({ estoque: { $type: "string" } })            // prod_4 Monitor (estoque: '25')
```
Correção possível da inconsistência:
```js
db.produtos.updateOne({ _id: "prod_4" }, { $set: { estoque: 25 } })
```

### 7. `$regex`
```js
db.produtos.find({ nome: /^Teclado/ })
// prod_1 Teclado Mecânico RGB Pro, prod_5 Teclado Básico USB

db.produtos.find({ nome: { $regex: "gamer.*Pro$", $options: "i" } })
// prod_3 Notebook Gamer Pro
// alternativa: db.produtos.find({ $and: [ { nome: /gamer/i }, { nome: /Pro$/ } ] })
```
> "Teclado Mecânico RGB Pro" termina com *Pro* mas não contém *gamer*, por isso não aparece.

---

## Performance e Indexação

### 8. `explain` sem índice
```js
db.clientes.find({ email: "ana.silva@email.com" }).explain("executionStats")
```
| campo | valor |
|---|---|
| `stage` | **COLLSCAN** |
| `totalDocsExamined` | 3 (todos os clientes) |
| `executionTimeMillis` | 0 |

### 9. Índice único
```js
db.clientes.createIndex({ email: 1 }, { unique: true })   // "email_1"
```
- Novo `explain`: `stage` = **EXPRESS_IXSCAN** (no MongoDB 8, busca por igualdade em índice único usa esse atalho; em versões anteriores aparece **FETCH → IXSCAN**). `totalKeysExamined: 1`, `totalDocsExamined: 1`.
- Inserção duplicada:
```js
db.clientes.insertOne({ _id: "cli_4", nome: "Ana Clone", email: "ana.silva@email.com", status: "ativo" })
// E11000 duplicate key error collection: ecommerce_pratica.clientes index: email_1 dup key: { email: "ana.silva@email.com" }
```

### 10. Índice composto e Regra ESR
```js
db.produtos.createIndex({ categoria: 1, nome: 1, preco: 1 })
//                         Equality     Sort     Range

db.produtos.find({ categoria: "perifericos", preco: { $gte: 100, $lte: 1500 } }).sort({ nome: 1 })
// Mouse Gamer Sem Fio (180), Teclado Mecânico RGB Pro (450)
```
**Regra do Prefixo:** o índice é uma lista ordenada primeiro por `categoria`, depois por `nome` dentro de cada categoria, e por `preco` dentro de cada nome.
- Busca **só por `categoria`** → usa o prefixo `{categoria}` → `IXSCAN` (verificado no explain).
- Busca **só por `preco`** → `preco` não é o primeiro campo; os preços estão espalhados em várias partes do índice, então não há como "pular" direto para eles → `COLLSCAN` (verificado no explain).

### 11. Índices especializados
```js
db.produtos.createIndex({ tags: 1 })                                   // Multichave (isMultiKey: true)
db.clientes.createIndex({ nome: 1 }, { partialFilterExpression: { status: "ativo" } })   // Parcial
db.sessoes.createIndex({ dataCriacao: 1 }, { expireAfterSeconds: 3600 })                // TTL 1h
```

### 12. Gerenciamento
```js
db.produtos.getIndexes()
// [ { key: { _id: 1 }, name: '_id_' },
//   { key: { categoria: 1, nome: 1, preco: 1 }, name: 'categoria_1_nome_1_preco_1' },
//   { key: { tags: 1 }, name: 'tags_1' } ]

db.produtos.dropIndex("tags_1")      // ou db.produtos.dropIndex({ tags: 1 })
// { nIndexesWas: 3, ok: 1 }
```

---

## Aggregation Framework – Pipeline Básico

### 13. `$match` + `$group`
```js
db.pedidos.aggregate([
  { $match: { status: "entregue" } },
  { $group: { _id: null, faturamento_total: { $sum: "$valor_total" }, quantidade_pedidos: { $sum: 1 } } }
])
// { _id: null, faturamento_total: 3780, quantidade_pedidos: 3 }
```

### 14. `$group` + `$project`
```js
db.produtos.aggregate([
  { $group: {
      _id: "$categoria",
      preco_medio: { $avg: "$preco" },
      maior_preco: { $max: "$preco" },
      menor_preco: { $min: "$preco" }
  } },
  { $project: { _id: 0, categoria: "$_id", preco_medio: 1, maior_preco: 1, menor_preco: 1 } }
])
```
| categoria | preco_medio | maior_preco | menor_preco |
|---|---|---|---|
| eletronicos | 7800 | 7800 | 7800 |
| perifericos | 231.67 | 450 | 65 |
| monitores | 1350 | 1350 | 1350 |

### 15. Campo calculado (`$multiply`)
```js
db.produtos.aggregate([
  { $match: { categoria: "perifericos" } },
  { $project: { _id: 0, nome: 1, preco_com_taxa: { $multiply: ["$preco", 1.10] } } }
])
// Mouse Gamer Sem Fio 198 | Teclado Básico USB 71.5 | Teclado Mecânico RGB Pro 495
```
> Aparece `198.00000000000003` por causa do ponto flutuante. Para arredondar: `{ $round: [ { $multiply: ["$preco", 1.10] }, 2 ] }`.

### 16. Top-N e paginação
```js
// 2 categorias com maior média de preço
db.produtos.aggregate([
  { $group: { _id: "$categoria", media_de_preco: { $avg: "$preco" } } },
  { $sort: { media_de_preco: -1 } },
  { $limit: 2 }
])
// eletronicos 7800, monitores 1350

// Página 2, 2 itens por página, do mais caro para o mais barato
db.produtos.aggregate([
  { $sort: { preco: -1 } },
  { $skip: 2 },        // (pagina - 1) * itensPorPagina
  { $limit: 2 }
])
// prod_1 Teclado Mecânico (450), prod_2 Mouse (180)
// (Página 1 seria Notebook 7800 e Monitor 1350)
```

---

## Aggregation Avançado, Junções e Modelagem

### 17. `$unwind`
```js
// média global
db.produtos.aggregate([
  { $unwind: "$notas" },
  { $group: { _id: null, media_geral: { $avg: "$notas" } } }
])
// media_geral: 4.0588  (69 pontos / 17 notas)

// média por produto
db.produtos.aggregate([
  { $unwind: "$notas" },
  { $group: { _id: "$nome", media_produto: { $avg: "$notas" } } },
  { $sort: { media_produto: -1 } }
])
```
| produto | média |
|---|---|
| Teclado Mecânico RGB Pro | 4.75 |
| Mouse Gamer Sem Fio | 4.33 |
| Notebook Gamer Pro | 4.25 |
| Monitor Ultrawide 29 | 3.67 |
| Teclado Básico USB | 3.00 |

> Atalho sem `$unwind`: `{ $project: { nome: 1, media: { $avg: "$notas" } } }` — o `$avg` em `$project` aceita array diretamente.

### 18. `$out` e `$merge`
```js
db.produtos.aggregate([
  { $unwind: "$notas" },
  { $group: { _id: "$nome", media_produto: { $avg: "$notas" } } },
  { $sort: { media_produto: -1 } },
  { $out: "resumo_avaliacoes" }          // último estágio
])
db.resumo_avaliacoes.find()             // 5 documentos
```
**Diferença `$out` × `$merge`:**

| | `$out` | `$merge` |
|---|---|---|
| Coleção destino | **substitui** a coleção inteira a cada execução | **mescla** com o que já existe |
| Docs que não vieram no resultado | são perdidos | permanecem |
| Controle | nenhum | `on` (chave de junção), `whenMatched` (`replace`, `merge`, `keepExisting`, `fail`, pipeline) e `whenNotMatched` (`insert`, `discard`, `fail`) |
| Uso típico | snapshot completo / relatório recriado do zero | atualização incremental diária |

Exemplo incremental:
```js
db.produtos.aggregate([
  { $unwind: "$notas" },
  { $group: { _id: "$nome", media_produto: { $avg: "$notas" } } },
  { $merge: { into: "resumo_avaliacoes", on: "_id", whenMatched: "replace", whenNotMatched: "insert" } }
])
```
Assim, se amanhã o pipeline processar só os produtos avaliados no dia (`$match` por data), apenas eles são atualizados e o restante do resumo é preservado — com `$out` o resumo ficaria só com os produtos do dia.

### 19. `$lookup` + `$unwind` + `$project`
```js
db.pedidos.aggregate([
  { $match: { status: "entregue" } },
  { $lookup: {
      from: "clientes",
      localField: "cliente_id",
      foreignField: "_id",
      as: "dados_cliente"
  } },
  { $unwind: "$dados_cliente" },                     // array -> objeto
  { $project: { _id: 1, valor_total: 1, nome_cliente: "$dados_cliente.nome" } }
])
```
| _id | valor_total | nome_cliente |
|---|---|---|
| 101 | 900 | Ana Silva |
| 102 | 180 | Ana Silva |
| 104 | 2700 | Carla Souza |

### 20. Desafio de modelagem

**Cenário A – usuário com 1 a 3 endereços → Embutir.**
Relação *um-para-poucos*, quantidade pequena e previsível, o endereço não existe sem o usuário e é lido junto com o perfil. Uma única leitura traz tudo, a atualização é atômica no documento e o tamanho fica muito longe dos 16 MB.
```js
{ _id: "user123", nome: "João", enderecos: [ { tipo: "casa", rua: "...", cidade: "..." } ] }
```

**Cenário B – modelo de carro com ~400 peças consultadas também por fabricante → Referenciar com array de IDs no pai.**
Relação *um-para-muitos* (centenas). Embutir 400 peças detalhadas deixaria o documento do carro pesado e duplicaria peças usadas em vários modelos; além disso, as peças precisam ser consultadas **de forma independente** (por fabricante), o que pede uma coleção própria (`pecas`, com índice em `fabricante`). 400 IDs num array é pequeno e não ameaça o limite de 16 MB. Para montar o carro completo usa-se `$lookup` (ou duas consultas).
```js
// carros
{ _id: "carro_fusion", modelo: "Ford Fusion", pecas: ["id_motor_123", "id_cambio_456", ...] }
// pecas
{ _id: "id_motor_123", nome: "Motor 2.0 Turbo", fabricante: "Ford" }
```

**Cenário C – sensor IoT com milhões de registros/mês → Referência reversa (ID do pai no filho).**
Relação *um-para-milhões* e crescimento ilimitado. Embutir os logs, ou mesmo guardar um array de IDs no sensor, estouraria rapidamente os 16 MB e tornaria cada escrita um update num documento gigante. Cada registro de telemetria vira um documento próprio com `sensor_id`; escrever é só um `insert` barato, e a leitura é `find({ sensor_id: ... })` com índice em `{ sensor_id: 1, timestamp: -1 }` (opcionalmente TTL ou *time series collection* para dados antigos).
```js
// sensores
{ _id: "sensor_01", local: "Galpão A" }
// telemetria (milhões)
{ sensor_id: "sensor_01", timestamp: ISODate("..."), temperatura: 23.4 }
```
