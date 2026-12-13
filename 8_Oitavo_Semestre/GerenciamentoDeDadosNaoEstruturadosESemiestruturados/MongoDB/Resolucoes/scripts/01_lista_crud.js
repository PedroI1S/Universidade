// =====================================================================
// Resolução - Lista de Exercícios Práticos: MongoDB - Fundamentos e CRUD
// Execução:  mongosh --file 01_lista_crud.js
// (ou cole bloco a bloco dentro do mongosh)
// =====================================================================

// ---------------------------------------------------------------------
// PARTE 1 - Comandos Básicos
// ---------------------------------------------------------------------

// 1. Navegação básica
// No terminal:  mongosh
// show dbs                 -> lista os bancos (no script: db.adminCommand)
// use codeacademy          -> troca o contexto (no script: db.getSiblingDB)
// db                       -> mostra o banco atual
printjson(db.adminCommand({ listDatabases: 1 }).databases.map(d => d.name)); // = show dbs
db = db.getSiblingDB("codeacademy");                                         // = use codeacademy
print("Banco atual:", db.getName());                                         // = db
db.alunos.drop(); // garante que o exercício comece com a coleção vazia

// 2. Inserção única (insertOne)
printjson(db.alunos.insertOne({
  nome: "Carlos Mendes",
  idade: 25,
  cidade: "São Paulo",
  curso_ativo: "JavaScript Básico"
}));

// 3. Inserção múltipla (insertMany)
printjson(db.alunos.insertMany([
  { nome: "Ana Rosa",    idade: 22, cidade: "Curitiba",       tags: ["front-end", "design"] },
  { nome: "Bruno Silva", idade: 30, cidade: "Rio de Janeiro", tags: ["back-end", "node"] },
  { nome: "Camila Dias", idade: 28, cidade: "Belo Horizonte", tags: ["front-end", "react"] }
]));

// 4. Chave primária customizada (_id = CPF)
printjson(db.alunos.insertOne({ _id: "11122233344", nome: "Diego", idade: 35 }));

// ---------------------------------------------------------------------
// PARTE 2 - Read
// ---------------------------------------------------------------------

// 5. Busca geral e simples
print("\n5a) Todos:");           printjson(db.alunos.find({}).toArray());
print("\n5b) Ana Rosa:");        printjson(db.alunos.find({ nome: "Ana Rosa" }).toArray());

// 6. Operadores de comparação
print("\n6a) idade > 25:");      printjson(db.alunos.find({ idade: { $gt: 25 } }, { nome: 1, idade: 1, _id: 0 }).toArray());
print("\n6b) idade <= 28:");     printjson(db.alunos.find({ idade: { $lte: 28 } }, { nome: 1, idade: 1, _id: 0 }).toArray());
print("\n6c) cidade != SP:");    printjson(db.alunos.find({ cidade: { $ne: "São Paulo" } }, { nome: 1, cidade: 1, _id: 0 }).toArray());

// 7. Operadores lógicos / múltiplos valores
print("\n7a) $in:");
printjson(db.alunos.find({ cidade: { $in: ["Curitiba", "Belo Horizonte"] } }, { nome: 1, cidade: 1, _id: 0 }).toArray());
print("\n7b) $or:");
printjson(db.alunos.find({ $or: [ { idade: { $gt: 29 } }, { cidade: "São Paulo" } ] }, { nome: 1, idade: 1, cidade: 1, _id: 0 }).toArray());

// 8. Projeção
print("\n8a) só nome e cidade:");     printjson(db.alunos.find({}, { nome: 1, cidade: 1 }).toArray());
print("\n8b) sem _id:");              printjson(db.alunos.find({}, { nome: 1, cidade: 1, _id: 0 }).toArray());
print("\n8c) exclusão:");             printjson(db.alunos.find({ nome: "Carlos Mendes" }, { idade: 0, curso_ativo: 0 }).toArray());

// 9. findOne e contagem
print("\n9a) findOne front-end:");    printjson(db.alunos.findOne({ tags: "front-end" }));
print("\n9b) idade > 20:", db.alunos.countDocuments({ idade: { $gt: 20 } }));

// ---------------------------------------------------------------------
// PARTE 3 - Update
// ---------------------------------------------------------------------

// 10. Modificadores básicos
printjson(db.alunos.updateOne({ nome: "Carlos Mendes" }, { $set:   { cidade: "Campinas" } }));
printjson(db.alunos.updateOne({ nome: "Bruno Silva" },   { $inc:   { idade: 1 } }));
printjson(db.alunos.updateOne({ nome: "Carlos Mendes" }, { $unset: { curso_ativo: "" } }));
printjson(db.alunos.updateMany({},                       { $rename: { cidade: "localizacao" } }));

// 11. updateMany - status "ativo" para idade >= 25
printjson(db.alunos.updateMany({ idade: { $gte: 25 } }, { $set: { status: "ativo" } }));

// 12. Upsert
printjson(db.alunos.updateOne(
  { nome: "Fernanda Lima" },
  { $set: { idade: 24 } },
  { upsert: true }
));

// 13. Operadores de array: $push, $addToSet, $push + $each
printjson(db.alunos.updateOne({ nome: "Ana Rosa" },    { $push:     { tags: "javascript" } }));
printjson(db.alunos.updateOne({ nome: "Ana Rosa" },    { $addToSet: { tags: "front-end" } })); // modifiedCount: 0 -> não duplicou
print("Tags da Ana:"); printjson(db.alunos.findOne({ nome: "Ana Rosa" }, { tags: 1, _id: 0 }));
printjson(db.alunos.updateOne({ nome: "Bruno Silva" }, { $push:     { tags: { $each: ["html", "css"] } } }));

// 14. Remoção em arrays: $pull, $pop e posicional $
printjson(db.alunos.updateOne({ nome: "Camila Dias" }, { $pull: { tags: "react" } }));
printjson(db.alunos.updateOne({ nome: "Ana Rosa" },    { $pop:  { tags: 1 } }));   // 1 = último, -1 = primeiro

// Preparação: dar ao Bruno o array de cursos do enunciado
db.alunos.updateOne(
  { nome: "Bruno Silva" },
  { $set: { cursos: [ { nome: "Node", nota: 7 }, { nome: "MongoDB", nota: 5 } ] } }
);
// Resposta: atualizar só a nota do curso MongoDB com o operador posicional $
printjson(db.alunos.updateOne(
  { nome: "Bruno Silva", "cursos.nome": "MongoDB" },
  { $set: { "cursos.$.nota": 9 } }
));
print("Bruno após updates:"); printjson(db.alunos.findOne({ nome: "Bruno Silva" }));

// ---------------------------------------------------------------------
// PARTE 4 - Delete
// ---------------------------------------------------------------------

// 15. deleteOne - Diego (pelo _id/CPF)
printjson(db.alunos.deleteOne({ _id: "11122233344" }));

// 16. deleteMany - quem mora no Rio (campo já renomeado para localizacao)
printjson(db.alunos.deleteMany({ localizacao: "Rio de Janeiro" }));

// 17. Limpando a casa
printjson(db.alunos.deleteMany({}));            // apaga os documentos, mantém coleção e índices
print("Docs restantes:", db.alunos.countDocuments({}));
printjson(db.alunos.drop());                    // remove a coleção inteira (estrutura + índices)
