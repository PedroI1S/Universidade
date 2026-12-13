// =====================================================================
// Resolução - Laboratório Prático: Governança, Consultas Avançadas e Índices
// Execução:  mongosh --file 02_lab_governanca_consultas_indices.js
// =====================================================================

db = db.getSiblingDB("lab_governanca");   // = use lab_governanca
db.dropDatabase();                          // começa do zero

// =====================================================================
// GOVERNANÇA (Schema Validation)
// =====================================================================

// 1, 2 e 3. createCollection + $jsonSchema + bsonType/required + RegEx
db.createCollection("clientes", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["cpf", "nome", "email"],          // campos obrigatórios
      properties: {
        nome:  { bsonType: "string", description: "O nome deve ser uma string" },
        cpf:   { bsonType: "string", pattern: "^[0-9]{11}$", description: "CPF: string com 11 dígitos" },
        email: { bsonType: "string", pattern: "^.+@.+$",     description: "E-mail inválido" }
      }
    }
  },
  validationLevel: "strict",   // padrão: valida inserts e updates
  validationAction: "error"    // padrão: rejeita o que não passar
});

// Inserção válida (passa na validação)
printjson(db.clientes.insertOne({ cpf: "12345678901", nome: "Ana Silva", email: "ana@email.com" }));

// 4. Teste de rejeição
try {
  db.clientes.insertOne({ nome: "João", cpf: "123" });   // sem e-mail e CPF curto
} catch (e) {
  print("4) ERRO ESPERADO:", e.message);                 // -> Document failed validation
  printjson(e.errInfo?.details?.schemaRulesNotSatisfied);
}

// 5. collMod: adiciona a obrigatoriedade do campo telefone
printjson(db.runCommand({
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
}));
try {
  db.clientes.insertOne({ cpf: "98765432100", nome: "Sem Telefone", email: "x@email.com" });
} catch (e) {
  print("5) ERRO ESPERADO (falta telefone):", e.message);
}
// Obs.: documentos antigos (Ana, sem telefone) continuam no banco; a regra vale
// para novas escritas. Com validationLevel "moderate", updates em docs já
// inválidos também seriam liberados.

// =====================================================================
// CONSULTAS AVANÇADAS - massa de dados
// =====================================================================
db.produtos.insertMany([
  { nome: "Teclado Mecânico RGB Pro", categoria: "perifericos", preco: 450,  avaliacao: 4.8, estoque: 15,
    tags: ["gamer", "rgb", "mecanico"], estoque_por_loja: [ { loja: "PR", quantidade: 10 }, { loja: "SP", quantidade: 5 } ] },
  { nome: "Mouse Gamer Sem Fio", categoria: "perifericos", preco: 180, preco_promocional: 150, avaliacao: 4.5, estoque: 120,
    tags: ["gamer", "wireless"], estoque_por_loja: [ { loja: "PR", quantidade: 40 }, { loja: "RJ", quantidade: 80 } ] },
  { nome: "Notebook Gamer Pro", categoria: "eletronicos", preco: 7800, avaliacao: 4.6, estoque: 8,
    tags: ["gamer", "notebook", "rgb"], estoque_por_loja: [ { loja: "SP", quantidade: 6 }, { loja: "RJ", quantidade: 2 } ] },
  { nome: "Monitor Ultrawide 29", categoria: "monitores", preco: 1350, avaliacao: 4.0, estoque: "25", // string proposital
    tags: ["escritorio", "ultrawide"], estoque_por_loja: [ { loja: "PR", quantidade: 15 }, { loja: "RJ", quantidade: 10 } ] },
  { nome: "Teclado Básico USB", categoria: "perifericos", preco: 65, avaliacao: 3.2, estoque: 200,
    tags: ["escritorio"], estoque_por_loja: [ { loja: "SP", quantidade: 200 } ] },
  { nome: "Headset 7.1", categoria: "perifericos", preco: 320, avaliacao: 4.1, estoque: 18,
    tags: ["gamer", "audio"], estoque_por_loja: [ { loja: "RJ", quantidade: 18 } ] }
]);

const P = { nome: 1, _id: 0 }; // projeção usada só para deixar a saída curta

// 1. AND implícito (categoria) + $or explícito
print("\nC1) perifericos E (estoque > 100 OU preco < 200):");
printjson(db.produtos.find({
  categoria: "perifericos",
  $or: [ { estoque: { $gt: 100 } }, { preco: { $lt: 200 } } ]
}, P).toArray());

// 2. $nor - nem preço > 1000, nem estoque < 20
print("\nC2) $nor:");
printjson(db.produtos.find({ $nor: [ { preco: { $gt: 1000 } }, { estoque: { $lt: 20 } } ] }, P).toArray());
// Atenção: o Monitor (estoque "25" string) entra no resultado? Ele tem preco > 1000, então não.
// Comparações numéricas não casam com strings (type bracketing), por isso
// "25" nunca é considerado < 20.

// 3. $size - exatamente 2 tags
print("\nC3) $size 2:");
printjson(db.produtos.find({ tags: { $size: 2 } }, P).toArray());

// 4. $elemMatch - loja RJ com quantidade > 10 no MESMO elemento
print("\nC4) $elemMatch RJ > 10:");
printjson(db.produtos.find({ estoque_por_loja: { $elemMatch: { loja: "RJ", quantidade: { $gt: 10 } } } }, P).toArray());
// Comparação com a forma ERRADA (condições podem casar em elementos diferentes):
print("    forma errada (sem $elemMatch):");
printjson(db.produtos.find({ "estoque_por_loja.loja": "RJ", "estoque_por_loja.quantidade": { $gt: 10 } }, P).toArray());

// 5. $exists e $type
print("\nC5a) sem preco_promocional:");
printjson(db.produtos.find({ preco_promocional: { $exists: false } }, P).toArray());
print("C5b) estoque salvo como string:");
printjson(db.produtos.find({ estoque: { $type: "string" } }, { nome: 1, estoque: 1, _id: 0 }).toArray());

// 6. RegEx - nome começando com "Teclado"
print("\nC6) /^Teclado/:");
printjson(db.produtos.find({ nome: /^Teclado/ }, P).toArray());

// =====================================================================
// INDEXAÇÃO
// =====================================================================
// massa de clientes (agora telefone é obrigatório)
const docs = [];
for (let i = 1; i <= 5000; i++) {
  docs.push({ cpf: String(10000000000 + i), nome: "Cliente " + i, email: `cliente${i}@email.com`, telefone: "46999990000" });
}
db.clientes.insertMany(docs);

// 1. explain sem índice -> COLLSCAN
let st = db.clientes.find({ email: "cliente4321@email.com" }).explain("executionStats");
print("\nI1) stage:", st.queryPlanner.winningPlan.stage,
      "| totalDocsExamined:", st.executionStats.totalDocsExamined,
      "| executionTimeMillis:", st.executionStats.executionTimeMillis);

// 2. índice de campo único -> IXSCAN
printjson(db.clientes.createIndex({ email: 1 }));
st = db.clientes.find({ email: "cliente4321@email.com" }).explain("executionStats");
print("I2) stage:", st.queryPlanner.winningPlan.stage, "->", st.queryPlanner.winningPlan.inputStage.stage,
      "| totalKeysExamined:", st.executionStats.totalKeysExamined,
      "| totalDocsExamined:", st.executionStats.totalDocsExamined,
      "| executionTimeMillis:", st.executionStats.executionTimeMillis);

// 3. Índice composto pela regra ESR: Equality (categoria), Sort (avaliacao), Range (preco)
printjson(db.produtos.createIndex({ categoria: 1, avaliacao: -1, preco: 1 }));
// Consulta que ele atende:
printjson(db.produtos.find({ categoria: "perifericos", preco: { $gt: 100, $lt: 500 } }, P).sort({ avaliacao: -1 }).toArray());

// 4. Índice único em email.
// Já existe "email_1" (não único) do passo 2 com a MESMA chave; o MongoDB não
// deixa criar outro com a mesma chave e opções diferentes, então removemos antes.
db.clientes.dropIndex("email_1");
printjson(db.clientes.createIndex({ email: 1 }, { unique: true }));
try {
  db.clientes.insertOne({ cpf: "55555555555", nome: "Duplicado", email: "cliente1@email.com", telefone: "46" });
} catch (e) {
  print("I4) ERRO ESPERADO:", e.message);   // E11000 duplicate key error
}

// 5. Índice TTL em sessoes_cache (expira em 1 hora)
db.sessoes_cache.insertOne({ usuario: "cli_1", token: "abc", dataCriacao: new Date() });
printjson(db.sessoes_cache.createIndex({ dataCriacao: 1 }, { expireAfterSeconds: 3600 }));

// 6. Gerenciamento: listar e remover
print("\nI6) índices de produtos:");  printjson(db.produtos.getIndexes());
printjson(db.produtos.dropIndex("categoria_1_avaliacao_-1_preco_1"));   // pelo nome
// ou: db.produtos.dropIndex({ categoria: 1, avaliacao: -1, preco: 1 }) // pela especificação
print("índices de clientes:");        printjson(db.clientes.getIndexes().map(i => i.name));
