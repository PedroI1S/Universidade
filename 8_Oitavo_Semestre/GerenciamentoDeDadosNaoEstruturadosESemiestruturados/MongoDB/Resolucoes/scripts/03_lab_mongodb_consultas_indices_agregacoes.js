// =====================================================================
// Resolução - Laboratório MongoDB
// Consultas Avançadas, Indexação, Agregações e Junções
// Execução:  mongosh --file 03_lab_mongodb_consultas_indices_agregacoes.js
// =====================================================================

// ---------------------------------------------------------------------
// Preparação do ambiente (script de carga do enunciado)
// ---------------------------------------------------------------------
db = db.getSiblingDB("ecommerce_pratica");   // = use ecommerce_pratica
db.dropDatabase();

db.produtos.insertMany([
  { _id: "prod_1", nome: "Teclado Mecânico RGB Pro", categoria: "perifericos", preco: 450.00, estoque: 15,
    tags: ["gamer", "rgb", "mecanico"], notas: [5, 5, 4, 5],
    estoque_por_loja: [ { loja: "PR", quantidade: 10 }, { loja: "SP", quantidade: 5 } ] },
  { _id: "prod_2", nome: "Mouse Gamer Sem Fio", categoria: "perifericos", preco: 180.00, preco_promocional: 150.00, estoque: 120,
    tags: ["gamer", "wireless"], notas: [4, 4, 5],
    estoque_por_loja: [ { loja: "PR", quantidade: 40 }, { loja: "RJ", quantidade: 80 } ] },
  { _id: "prod_3", nome: "Notebook Gamer Pro", categoria: "eletronicos", preco: 7800.00, estoque: 8,
    tags: ["gamer", "notebook", "rgb"], notas: [5, 4, 3, 5],
    estoque_por_loja: [ { loja: "SP", quantidade: 6 }, { loja: "RJ", quantidade: 2 } ] },
  { _id: "prod_4", nome: "Monitor Ultrawide 29", categoria: "monitores", preco: 1350.00, estoque: "25", // string proposital
    tags: ["escritorio", "ultrawide"], notas: [4, 3, 4],
    estoque_por_loja: [ { loja: "PR", quantidade: 15 }, { loja: "RJ", quantidade: 10 } ] },
  { _id: "prod_5", nome: "Teclado Básico USB", categoria: "perifericos", preco: 65.00, estoque: 200,
    tags: ["escritorio"], notas: [3, 2, 4],
    estoque_por_loja: [ { loja: "SP", quantidade: 200 } ] }
]);
db.clientes.insertMany([
  { _id: "cli_1", nome: "Ana Silva",   email: "ana.silva@email.com",   status: "ativo",
    endereco: { rua: "Av. Brasil", cidade: "Pato Branco", estado: "PR" } },
  { _id: "cli_2", nome: "Bruno Costa", email: "bruno.costa@email.com", status: "inativo",
    endereco: { rua: "Rua Augusta", cidade: "São Paulo", estado: "SP" } },
  { _id: "cli_3", nome: "Carla Souza", email: "carla.souza@email.com", status: "ativo",
    endereco: { rua: "Rua das Flores", cidade: "Curitiba", estado: "PR" } }
]);
db.pedidos.insertMany([
  { _id: 101, cliente_id: "cli_1", produto_id: "prod_1", quantidade: 2, valor_total: 900.00,  status: "entregue" },
  { _id: 102, cliente_id: "cli_1", produto_id: "prod_2", quantidade: 1, valor_total: 180.00,  status: "entregue" },
  { _id: 103, cliente_id: "cli_2", produto_id: "prod_3", quantidade: 1, valor_total: 7800.00, status: "cancelado" },
  { _id: 104, cliente_id: "cli_3", produto_id: "prod_4", quantidade: 2, valor_total: 2700.00, status: "entregue" },
  { _id: 105, cliente_id: "cli_3", produto_id: "prod_1", quantidade: 1, valor_total: 450.00,  status: "processando" }
]);
db.sessoes.insertMany([
  { usuario_id: "cli_1", token: "abc123", dataCriacao: new Date() },
  { usuario_id: "cli_3", token: "xyz789", dataCriacao: new Date() }
]);

const P = { nome: 1 }; // projeção curta só para a saída ficar legível
function show(titulo, x) { print("\n" + titulo); printjson(x); }

// =====================================================================
// CONSULTAS AVANÇADAS
// =====================================================================

// 1. $and (implícito) + $or
show("1) perifericos E (estoque > 100 OU preco < 200)", db.produtos.find({
  categoria: "perifericos",
  $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ]
}, P).toArray());
// Versão com $and explícito (mesmo resultado):
// db.produtos.find({ $and: [ { categoria: "perifericos" },
//                            { $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ] } ] })

// 2. $nor
show("2) nem preco > 1000, nem estoque < 20", db.produtos.find({
  $nor: [ { preco: { $gt: 1000 } }, { estoque: { $lt: 20 } } ]
}, P).toArray());

// 3. Notação de ponto
show("3) clientes do PR", db.clientes.find({ "endereco.estado": "PR" }, { nome: 1, "endereco.cidade": 1 }).toArray());

// 4. $all e $size
show("4a) tags gamer E rgb ($all)", db.produtos.find({ tags: { $all: ["gamer", "rgb"] } }, P).toArray());
show("4b) exatamente 2 tags ($size)", db.produtos.find({ tags: { $size: 2 } }, P).toArray());

// 5. $elemMatch
show("5) RJ com quantidade > 10 ($elemMatch)", db.produtos.find({
  estoque_por_loja: { $elemMatch: { loja: "RJ", quantidade: { $gt: 10 } } }
}, P).toArray());

// 6. $exists e $type
show("6a) sem preco_promocional", db.produtos.find({ preco_promocional: { $exists: false } }, P).toArray());
show("6b) estoque gravado como string", db.produtos.find({ estoque: { $type: "string" } }, { nome: 1, estoque: 1 }).toArray());

// 7. $regex
show("7a) nome começa com Teclado", db.produtos.find({ nome: /^Teclado/ }, P).toArray());
show("7b) contém 'gamer' (case-insensitive) e termina com 'Pro'",
  db.produtos.find({ nome: { $regex: "gamer.*Pro$", $options: "i" } }, P).toArray());
// Alternativa com duas condições no mesmo campo:
// db.produtos.find({ $and: [ { nome: /gamer/i }, { nome: /Pro$/ } ] })

// =====================================================================
// PERFORMANCE E INDEXAÇÃO
// =====================================================================

// 8. explain sem índice
let ex = db.clientes.find({ email: "ana.silva@email.com" }).explain("executionStats");
print("\n8) stage:", ex.queryPlanner.winningPlan.stage,
      "| totalDocsExamined:", ex.executionStats.totalDocsExamined,
      "| executionTimeMillis:", ex.executionStats.executionTimeMillis);

// 9. Índice único em email
printjson(db.clientes.createIndex({ email: 1 }, { unique: true }));
ex = db.clientes.find({ email: "ana.silva@email.com" }).explain("executionStats");
print("9a) stage:", ex.queryPlanner.winningPlan.stage, "->", ex.queryPlanner.winningPlan.inputStage?.stage,
      "| totalKeysExamined:", ex.executionStats.totalKeysExamined,
      "| totalDocsExamined:", ex.executionStats.totalDocsExamined,
      "| executionTimeMillis:", ex.executionStats.executionTimeMillis);
// Obs.: por ser índice único com igualdade, o plano pode aparecer como EXPRESS_IXSCAN
// (otimização do MongoDB 8) ou FETCH -> IXSCAN. Ambos significam uso do índice.
try {
  db.clientes.insertOne({ _id: "cli_4", nome: "Ana Clone", email: "ana.silva@email.com", status: "ativo" });
} catch (e) {
  print("9b) ERRO ESPERADO:", e.message);   // E11000 duplicate key error
}

// 10. Índice composto - Regra ESR
// Consulta: categoria = X (Equality), ordenar por nome (Sort), preco entre 100 e 1500 (Range)
printjson(db.produtos.createIndex({ categoria: 1, nome: 1, preco: 1 }));
show("10) consulta atendida pelo índice ESR", db.produtos.find(
  { categoria: "perifericos", preco: { $gte: 100, $lte: 1500 } }, { nome: 1, preco: 1 }
).sort({ nome: 1 }).toArray());
// Regra do Prefixo: o índice está ordenado primeiro por categoria, depois por nome
// e só então por preco. Uma busca só por categoria usa o prefixo {categoria} -> IXSCAN.
// Uma busca só por preco não tem o primeiro campo do índice, então os valores de preco
// estão "espalhados" dentro de cada categoria/nome -> o MongoDB não consegue fazer
// uma busca direta e cai em COLLSCAN (ou varredura completa do índice).
print("10) só categoria ->", db.produtos.find({ categoria: "perifericos" }).explain().queryPlanner.winningPlan.inputStage?.stage);
print("10) só preco     ->", db.produtos.find({ preco: { $gt: 1000 } }).explain().queryPlanner.winningPlan.stage);

// 11. Índices especializados
printjson(db.produtos.createIndex({ tags: 1 }));                                      // Multichave (automático: tags é array)
print("11a) isMultiKey:", db.produtos.find({ tags: "gamer" }).explain().queryPlanner.winningPlan.inputStage?.isMultiKey);
printjson(db.clientes.createIndex({ nome: 1 }, { partialFilterExpression: { status: "ativo" } })); // Parcial
printjson(db.sessoes.createIndex({ dataCriacao: 1 }, { expireAfterSeconds: 3600 }));            // TTL (1 hora)

// 12. Gerenciamento
show("12) getIndexes de produtos", db.produtos.getIndexes());
printjson(db.produtos.dropIndex("tags_1"));          // ou db.produtos.dropIndex({ tags: 1 })
print("após dropIndex:", db.produtos.getIndexes().map(i => i.name));

// =====================================================================
// AGGREGATION FRAMEWORK - PIPELINE BÁSICO
// =====================================================================

// 13. $match + $group
show("13) faturamento dos pedidos entregues", db.pedidos.aggregate([
  { $match: { status: "entregue" } },
  { $group: { _id: null, faturamento_total: { $sum: "$valor_total" }, quantidade_pedidos: { $sum: 1 } } }
]).toArray());

// 14. $group + $project
show("14) estatísticas por categoria", db.produtos.aggregate([
  { $group: {
      _id: "$categoria",
      preco_medio: { $avg: "$preco" },
      maior_preco: { $max: "$preco" },
      menor_preco: { $min: "$preco" }
  } },
  { $project: { _id: 0, categoria: "$_id", preco_medio: 1, maior_preco: 1, menor_preco: 1 } }
]).toArray());

// 15. Campo calculado com $multiply
show("15) perifericos com taxa de 10%", db.produtos.aggregate([
  { $match: { categoria: "perifericos" } },
  { $project: { _id: 0, nome: 1, preco_com_taxa: { $multiply: ["$preco", 1.10] } } }
]).toArray());

// 16. Top-N e paginação
show("16a) top 2 categorias por preço médio", db.produtos.aggregate([
  { $group: { _id: "$categoria", media_de_preco: { $avg: "$preco" } } },
  { $sort: { media_de_preco: -1 } },
  { $limit: 2 }
]).toArray());
const pagina = 2, porPagina = 2;
show("16b) página 2 (2 itens por página), do mais caro ao mais barato", db.produtos.aggregate([
  { $sort: { preco: -1 } },
  { $skip: (pagina - 1) * porPagina },   // pula 2
  { $limit: porPagina },                 // pega 2
  { $project: { nome: 1, preco: 1 } }
]).toArray());

// =====================================================================
// AGGREGATION AVANÇADO, JUNÇÕES E MODELAGEM
// =====================================================================

// 17. $unwind
show("17a) média global das notas", db.produtos.aggregate([
  { $unwind: "$notas" },
  { $group: { _id: null, media_geral: { $avg: "$notas" } } }
]).toArray());
const mediaPorProduto = [
  { $unwind: "$notas" },
  { $group: { _id: "$nome", media_produto: { $avg: "$notas" } } },
  { $sort: { media_produto: -1 } }
];
show("17b) média por produto (melhor -> pior)", db.produtos.aggregate(mediaPorProduto).toArray());

// 18. $out e $merge
db.produtos.aggregate([...mediaPorProduto, { $out: "resumo_avaliacoes" }]);
show("18a) coleção resumo_avaliacoes ($out)", db.resumo_avaliacoes.find().toArray());
// $merge: em vez de apagar e recriar a coleção (como o $out), mescla o resultado:
// atualiza os documentos que já existem (mesmo _id) e insere os novos, preservando
// o resto da coleção. Ideal para atualização diária incremental.
db.produtos.aggregate([
  ...mediaPorProduto,
  { $merge: { into: "resumo_avaliacoes", on: "_id", whenMatched: "replace", whenNotMatched: "insert" } }
]);
print("18b) $merge executado; documentos:", db.resumo_avaliacoes.countDocuments());

// 19. $lookup + $unwind + $project
show("19) pedidos entregues com nome do cliente", db.pedidos.aggregate([
  { $match: { status: "entregue" } },
  { $lookup: { from: "clientes", localField: "cliente_id", foreignField: "_id", as: "dados_cliente" } },
  { $unwind: "$dados_cliente" },
  { $project: { _id: 1, valor_total: 1, nome_cliente: "$dados_cliente.nome" } }
]).toArray());

// 20. Modelagem - resposta teórica (ver o arquivo .md da resolução)
