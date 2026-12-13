//Pedro Mariano dos Santos - 2562790

// 1a) (0,5): Liste todos os produtos da categoria "perifericos" cujo preco seja maior ou
// igual a 100. Retorne somente os campos nome e preco, ocultando o campo _id.
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.find(
    { categoria: "perifericos", preco: { $gte: 100 } },
    { _id: 0, nome: 1, preco: 1 }
);

// 1b) (0,5): Retorne a contagem exata de quantos documentos na coleção pedidos possuem
// status diferente de "cancelado".
db = db.getSiblingDB("ecommerce_pratica");
db.pedidos.countDocuments(
    { status: { $ne: "cancelado" } }
);

// 2a) (0,5): Em uma única operação updateOne sobre o produto "prod_1", incremente o
// campo estoque em 10 unidades e tente adicionar a tag "mecanico" ao array tags
// garantindo que não haja duplicação.
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.updateOne(
    {_id: "prod_1"},
    {
        $inc: { estoque: 10 },
        $addToSet: { tags: "mecanico" }
    }
);

// 2b) (0,5): No produto "prod_2", atualize apenas a quantidade da loja "RJ" dentro do
// array estoque_por_loja para 95, utilizando o operador posicional $.
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.updateOne(
    { _id: "prod_2", "estoque_por_loja.loja": "RJ" },
    { $set: { "estoque_por_loja.$.quantidade": 95 } }
);

// 2c) (0,5): Escreva um comando updateOne com upsert: true na coleção clientes
// buscando pelo _id: "cli_4" para definir nome: "Diego Alves", email:
// "diego.alves@email.com" e status: "ativo", garantindo que o documento seja
// criado caso não exista.
db = db.getSiblingDB("ecommerce_pratica");
db.clientes.updateOne(
    { _id: "cli_4" },
    {
        $set: {
            nome: "Diego Alves",
            email: "diego.alves@email.com",
            status: "ativo"
        }
    },
    { upsert: true }
);

// 3a) (0,5): Liste os produtos que possuam simultaneamente as tags "gamer" e "rgb" OU
// que possuam exatamente 1 tag no array tags.
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.find(
        { $or: [
        {tags: { $all: ["gamer", "rgb"] }},
        {tags: { $size: 1 }} 
        ]
    }
);

// 3b) (0,5): Utilize $elemMatch no campo estoque_por_loja para listar os produtos que
// tenham estoque na loja "PR" com quantidade menor ou igual a 15.
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.find(
    { estoque_por_loja: { $elemMatch: { loja: "PR", quantidade: { $lte: 15 } } } }
);

// 3c) (0,5): Escreva uma consulta na coleção produtos que retorne documentos que
// atendam a qualquer uma das duas condições:
// 1. Não possuam o campo preco_promocional E tenham o nome terminado em
// "Pro" (sem diferenciar maiúsculas de minúsculas); OU
// 2. Tenham o campo estoque armazenado incorretamente como texto (string).
db = db.getSiblingDB("ecommerce_pratica");
db.produtos.find(
    { $or: [
        { $and: [
            {preco_promocional: { $exists: false}},
            {nome: { $regex: /Pro$/i }}
        ]},
        {estoque: { $type: "string" }}
    ]}
);

// 4) (1,0): Utilize db.createCollection para criar uma nova coleção chamada fornecedores com
// validação de esquema (validator + $jsonSchema) exigindo:
// ● bsonType: "object" e campos obrigatórios (required): "cnpj", "razao_social"
// e "email_contato".
// ● cnpj: tipo string, validado por expressão regular para aceitar exatamente 14 dígitos
// numéricos (^[0-9]{14}$).
// ● email_contato: tipo string, validado pelo padrão ^.+@.+$.
db = db.getSiblingDB("ecommerce_pratica");
db.createCollection("fornecedores", {
    validator: {
        $jsonSchema: {
            bsonType: "object",
            required: ["cnpj", "razao_social", "email_contato"],
            properties: {
                cnpj: {
                    bsonType: "string",
                    pattern: "^[0-9]{14}$"
                },
                razao_social: {
                    bsonType: "string"
                },
                email_contato: {
                    bsonType: "string",
                    pattern: "^.+@.+$"
                }
            }
        }
    }
})

// Considere que a consulta mais frequente sobre a coleção pedidos seja: buscar pedidos por
// status (igualdade), ordenados por valor_total de forma decrescente (ordenação), filtrando
// por quantidade maior que 1 (intervalo).
// 5a) (0,5): Escreva o comando createIndex ideal seguindo a Regra ESR (Equality, Sort,
// Range).
db = db.getSiblingDB("ecommerce_pratica");
db.pedidos.createIndex(
    { status: 1, valor_total: -1, quantidade: 1 }
);

// 5b) (0,5): Com base na Regra do Prefixo, explique por que esse índice acelera uma busca
// filtrando apenas por status, mas resulta em COLLSCAN em uma busca filtrando apenas
// por quantidade.
// R: Pela Regra do Prefixo, o índice composto { status, valor_total, quantidade } só pode ser
// aproveitado por consultas que usem seus campos a partir da esquerda: { status },
// { status, valor_total } ou { status, valor_total, quantidade }.
// Busca apenas por status: status é o primeiro campo (prefixo) do índice, que está ordenado
// primeiro por ele. O MongoDB vai direto ao trecho do índice com aquele status (IXSCAN).
// Busca apenas por quantidade: quantidade é o último campo e não forma um prefixo. Dentro do
// índice, os valores de quantidade estão espalhados, ordenados somente dentro de cada
// combinação de status e valor_total, então não há como "pular" direto até eles. O índice não
// é aproveitado e o MongoDB varre a coleção inteira (COLLSCAN).

// 6a) (0,5): Crie um índice parcial na coleção pedidos sobre o campo cliente_id (ordem
// crescente) que indexe apenas os documentos com status: "entregue".
db = db.getSiblingDB("ecommerce_pratica");
db.pedidos.createIndex(
    { cliente_id: 1 },
    { partialFilterExpression: { status: "entregue" } }
);

// 6b) (0,5): Crie um índice TTL na coleção sessoes sobre o campo dataCriacao para que
// os documentos expirarem automaticamente após 30 minutos.
db = db.getSiblingDB("ecommerce_pratica");
db.sessoes.createIndex(
    { dataCriacao: 1 },
    { expireAfterSeconds: 1800 }
);

// 7) (1,0 ponto): A partir da coleção pedidos, construa um pipeline de agregação que:
// 1. Filtre apenas os pedidos cujo status seja diferente de "cancelado".
// 2. Agrupe por cliente_id, calculando o valor total gasto (total_gasto) e a quantidade
// de pedidos (qtd_pedidos).
// 3. Ordene do maior total_gasto para o menor.
// 4. Projete o resultado ocultando _id e exibindo os campos cliente (com o valor do _id
// agrupado), total_gasto e qtd_pedidos.
db = db.getSiblingDB("ecommerce_pratica");
db.pedidos.aggregate([
    { $match: { status: { $ne: "cancelado" } } },
    {
        $group: {
            _id: "$cliente_id",
            total_gasto: { $sum: "$valor_total" },
            qtd_pedidos: { $sum: 1 }
        }
    },
    { $sort: { total_gasto: -1 } },
    {
        $project: {
            _id: 0,
            cliente: "$_id",
            total_gasto: 1,
            qtd_pedidos: 1
        }
    }
]); 

// 8) (1,2 ponto): Construa um pipeline a partir da coleção pedidos que:
// 1. Filtre apenas os pedidos com status: "entregue".
// 2. Faça $lookup com a coleção produtos (relacionando produto_id com _id de
// produtos), salvando o resultado no campo dados_produto.
// 3. Aplique $unwind em dados_produto.
// 4. Use $project para exibir apenas _id (número do pedido), quantidade, valor_total,
// produto (trazendo dados_produto.nome) e categoria (trazendo
// dados_produto.categoria)
db = db.getSiblingDB("ecommerce_pratica");
db.pedidos.aggregate([
    { $match: { status: "entregue" } },
    {
        $lookup: {
            from: "produtos",
            localField: "produto_id",
            foreignField: "_id",
            as: "dados_produto"
        }
    },
    { $unwind: "$dados_produto" },
    {
        $project: {
            _id: 1,
            quantidade: 1,
            valor_total: 1,
            produto: "$dados_produto.nome",
            categoria: "$dados_produto.categoria"
        }
    }
]);

// 9) (0,8 ponto): Para cada cenário abaixo, indique a estratégia recomendada (Embutir, Referenciar com Array de
// IDs no Pai ou Referência Reversa / ID do Pai no Filho) e justifique brevemente considerando o
// limite de 16 MB por documento e a performance de leitura/escrita:
//
// a) (0,4): Um sistema acadêmico onde cada aluno cadastra de 1 a 3 telefones de contato,
// sempre exibidos junto ao perfil.
// Estratégia recomendada: Embutir
// Justificativa: Como o número de telefones é pequeno (1 a 3) e sempre exibidos junto ao perfil, é mais eficiente armazená-los diretamente no documento do aluno, evitando consultas adicionais.

// b) (0,4): Uma plataforma de rastreamento de frotas onde cada caminhão gera milhares de
// registros de telemetria GPS por dia (milhões ao ano).
// Estratégia recomendada: Referência Reversa / ID do Pai no Filho
// Justificativa: É uma relação um-para-milhões com crescimento ilimitado. Embutir os registros, ou mesmo guardar um array de IDs no documento do caminhão, estouraria rapidamente o limite de 16 MB e transformaria cada escrita em um update de um documento gigante. Por isso, cada registro de telemetria vira um documento próprio em uma coleção separada, com o campo caminhao_id. Escrever é apenas um insert barato, e a leitura é feita com find({ caminhao_id: ... }) apoiado por um índice em { caminhao_id: 1, timestamp: -1 }, sem carregar os dados do caminhão.
