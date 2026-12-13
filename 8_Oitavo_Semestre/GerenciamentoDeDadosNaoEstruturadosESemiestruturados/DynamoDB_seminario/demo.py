import sys
from decimal import Decimal

import boto3
from boto3.dynamodb.conditions import Attr, Key

TABELA = "Pedidos"

PAUSAR = "--direto" not in sys.argv


def etapa(titulo):
    if PAUSAR:
        input("\n[Enter para continuar]")
    print("\n" + "=" * 60)
    print(titulo)
    print("=" * 60)


def mostrar(itens):
    for item in itens:
        print("  ", dict(item))


dynamodb = boto3.resource(
    "dynamodb",
    endpoint_url="http://localhost:8000",
    region_name="us-east-1",
    aws_access_key_id="fake",
    aws_secret_access_key="fake",
)
cliente = dynamodb.meta.client

# ------------------------------------------------------------------
etapa("1. Criar a tabela — só as CHAVES são declaradas, o resto é livre")
# ------------------------------------------------------------------
if TABELA in cliente.list_tables()["TableNames"]:
    dynamodb.Table(TABELA).delete()
    cliente.get_waiter("table_not_exists").wait(TableName=TABELA)

tabela = dynamodb.create_table(
    TableName=TABELA,
    KeySchema=[
        {"AttributeName": "cliente_id", "KeyType": "HASH"},
        {"AttributeName": "data_pedido", "KeyType": "RANGE"}, 
    ],
    AttributeDefinitions=[
        {"AttributeName": "cliente_id", "AttributeType": "S"},
        {"AttributeName": "data_pedido", "AttributeType": "S"},
    ],
    BillingMode="PAY_PER_REQUEST",
)
tabela.wait_until_exists()
print(f"Tabela '{TABELA}' criada. Status: {tabela.table_status}")

# ------------------------------------------------------------------
etapa("2. Inserir itens (put_item) — cada item pode ter atributos diferentes")
# ------------------------------------------------------------------
pedidos = [
    {"cliente_id": "ana", "data_pedido": "2026-10-02", "total": Decimal("150.90"),
     "status": "entregue", "itens": ["livro", "caneca"]},
    {"cliente_id": "ana", "data_pedido": "2026-11-15", "total": Decimal("89.00"),
     "status": "enviado"},
    {"cliente_id": "ana", "data_pedido": "2026-12-01", "total": Decimal("1200.00"),
     "status": "pendente", "cupom": "NATAL10"},
    {"cliente_id": "bruno", "data_pedido": "2026-11-20", "total": Decimal("45.50"),
     "status": "entregue", "endereco": {"cidade": "Curitiba", "uf": "PR"}},
    {"cliente_id": "carla", "data_pedido": "2026-12-02", "total": Decimal("300.00"),
     "status": "pendente"},
]
with tabela.batch_writer() as lote:
    for p in pedidos:
        lote.put_item(Item=p)
print(f"{len(pedidos)} pedidos inseridos. Repare: 'cupom' e 'endereco' existem só em alguns itens.")

# ------------------------------------------------------------------
etapa("3. get_item — busca pela chave completa (a operação mais rápida)")
# ------------------------------------------------------------------
resp = tabela.get_item(Key={"cliente_id": "ana", "data_pedido": "2026-12-01"})
print("Pedido da Ana em 2026-12-01:")
mostrar([resp["Item"]])

# ------------------------------------------------------------------
etapa("4. query — todos os pedidos de UMA partição, já ordenados pela sort key")
# ------------------------------------------------------------------
resp = tabela.query(KeyConditionExpression=Key("cliente_id").eq("ana"))
print("Todos os pedidos da Ana:")
mostrar(resp["Items"])

resp = tabela.query(
    KeyConditionExpression=Key("cliente_id").eq("ana") & Key("data_pedido").begins_with("2026-11")
)
print("\nPedidos da Ana em novembro (condição na sort key):")
mostrar(resp["Items"])

# ------------------------------------------------------------------
etapa("5. scan — sem a chave, o DynamoDB precisa ler a TABELA INTEIRA")
# ------------------------------------------------------------------
resp = tabela.scan(FilterExpression=Attr("status").eq("pendente"))
print("Pedidos pendentes (de qualquer cliente):")
mostrar(resp["Items"])
print(f"\nItens lidos: {resp['ScannedCount']}  |  itens devolvidos: {resp['Count']}")
print("-> O filtro é aplicado DEPOIS da leitura: você paga por tudo que foi lido.")
print("   No MongoDB bastaria um find({status: 'pendente'}) com um índice nesse campo.")

# ------------------------------------------------------------------
etapa("6. update_item — altera só um atributo, sem reescrever o item")
# ------------------------------------------------------------------
resp = tabela.update_item(
    Key={"cliente_id": "carla", "data_pedido": "2026-12-02"},
    UpdateExpression="SET #s = :novo",
    ExpressionAttributeNames={"#s": "status"},
    ExpressionAttributeValues={":novo": "enviado"},
    ReturnValues="ALL_NEW",
)
print("Pedido da Carla depois do update:")
mostrar([resp["Attributes"]])

# ------------------------------------------------------------------
etapa("7. PartiQL aceita valores escritos no texto, como o SQL: o perigo da injeção")
# ------------------------------------------------------------------
entrada = "x' OR \"cliente_id\" <> 'x"
print(f"Entrada do usuário: {entrada}")

comando = f"SELECT * FROM \"{TABELA}\" WHERE \"cliente_id\" = '{entrada}'"
resp = cliente.execute_statement(Statement=comando)
print("\n[ERRADO] concatenando, o comando virou:")
print("  ", comando)
print(f"   -> devolveu {len(resp['Items'])} pedidos, de: {sorted({i['cliente_id'] for i in resp['Items']})}")
print("   O apóstrofo fechou a string e o OR sempre verdadeiro virou código.")

resp = cliente.execute_statement(
    Statement=f'SELECT * FROM "{TABELA}" WHERE "cliente_id" = ?',
    Parameters=[entrada],
)
print("\n[CERTO] com placeholder '?':")
print(f"   -> devolveu {len(resp['Items'])} pedidos.")
print("   A entrada inteira foi tratada como UM valor: ninguém tem esse id.")

# ------------------------------------------------------------------
etapa("7b. PartiQL do jeito certo — valores sempre por '?'")
# ------------------------------------------------------------------
resp = cliente.execute_statement(
    Statement=f'SELECT * FROM "{TABELA}" WHERE "cliente_id" = ? AND "total" > ?',

    Parameters=["ana", Decimal("100")],
)
print('SELECT * FROM "Pedidos" WHERE "cliente_id" = ? AND "total" > ?   com Parameters = ["ana", 100]')
mostrar(resp["Items"])
print("\n-> Parece SQL, mas não tem JOIN, e sem cliente_id no WHERE vira um scan.")

# ------------------------------------------------------------------
etapa("8. delete_item")
# ------------------------------------------------------------------
tabela.delete_item(Key={"cliente_id": "bruno", "data_pedido": "2026-11-20"})
restantes = tabela.scan()["Count"]
print(f"Pedido do Bruno removido. Itens restantes na tabela: {restantes}")

print("\nFim da demo.")
