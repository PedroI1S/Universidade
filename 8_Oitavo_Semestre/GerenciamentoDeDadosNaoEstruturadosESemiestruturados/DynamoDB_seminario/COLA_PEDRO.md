# Cola — Pedro (slides 9 em diante + demo ao vivo)

## 1. O DynamoDB em 30 segundos (entenda isso e o resto encaixa)

- **Banco NoSQL chave-valor/documento, 100% gerenciado pela AWS (serverless).** Sem servidor, sem versão, sem manutenção.
- **Tudo gira em torno da chave primária.**
  - **Partition key** (`cliente_id`): passa por um hash → decide **em qual partição** o item mora.
  - **Sort key** (`data_pedido`): ordena os itens **dentro** da partição.
  - Mesma partition key = uma "item collection" (os 3 pedidos da Ana ficam juntos e ordenados).
- **Só a chave é declarada.** O resto do item é livre (por isso `cupom` só existe em um pedido).
- **A regra de ouro:** você precisa saber **as perguntas antes** de modelar a tabela. Consulta eficiente = consulta que parte da chave.

Frase-resumo pra usar: **"O MongoDB é flexível para consultar; o DynamoDB é previsível para escalar."**

## 2. Roteiro da sua parte

Ordem: **9 Casos de uso → 10 MongoDB → DEMO ao vivo (no lugar do 11) → 12 Produção → 13 Referências/Perguntas**

### Slide 9 — Casos de uso (~1 min)
Ideia central: **brilha no acesso por chave, sofre com consulta livre.**
- **Ótimo:** carrinho/sessão pelo id do usuário; pedidos de um cliente por data; tráfego com pico imprevisível (on-demand escala sozinho); escrita em várias regiões (global tables).
- **Ruim:** relatório ad hoc por qualquer coluna (→ relacional/data warehouse); JOIN (→ relacional); busca por texto livre (→ OpenSearch/Elasticsearch); arquivos > 400 KB (→ S3, guardando só a chave no item). E só existe na AWS.

Fala sugerida:
> "A própria AWS diz: não modele a tabela sem conhecer antes as perguntas que o sistema vai fazer. Se todas as perguntas partem de uma chave, como 'o carrinho do usuário X' ou 'os pedidos do cliente Y por data', o DynamoDB é ótimo. Se amanhã surgir uma consulta por um campo novo, eu preciso criar um índice secundário ou fazer um scan. Essa diferença leva à comparação com o MongoDB."

### Slide 10 — DynamoDB × MongoDB (~1,5 min)

| | DynamoDB | MongoDB |
|---|---|---|
| Consulta | só pela chave (get/query); outro campo → GSI ou scan | qualquer campo; aggregation pipeline |
| JOIN | não existe | `$lookup` (limitado) |
| Modelagem | começa pelos **padrões de acesso** | começa pelos **dados**, ajusta depois |
| Tamanho | 400 KB por item | 16 MB por documento |
| Escala | partições automáticas, invisíveis | sharding configurado (você escolhe a shard key) |
| Replicação | líder por partição, 3 AZs | replica set (primário + secundários) |
| Transações | ACID, até 100 itens / 4 MB | ACID multi-documento |
| Onde roda | só AWS | qualquer lugar / Atlas |

Fala sugerida:
> "Os dois guardam documentos JSON sem esquema fixo, então a diferença não é o formato, é **como se consulta**. No MongoDB eu gravo primeiro e decido as consultas depois, criando índice em qualquer campo. No DynamoDB eu decido as consultas antes e desenho a chave pra elas. Em troca, a latência é estável em qualquer tamanho e não tem nada pra operar. Vamos ver isso na prática." → **troca pro terminal**

#### ⚠️ "Então por que o DynamoDB seria melhor que o MongoDB?"
**Não diga que ele é mais rápido.** Numa busca por chave com índice, os dois respondem em milissegundos. A vantagem é **escala e operação**, não velocidade de consulta.

Onde o DynamoDB ganha:
1. **Nada para operar.** No MongoDB você (ou o Atlas, com você escolhendo) define máquina, replica set, versão, shard key e quando adicionar shards. No DynamoDB você cria a tabela; partição, réplica em 3 zonas, divisão e troca de máquina com defeito ficam com a AWS.
2. **Latência previsível em qualquer tamanho.** Só deixa consultar pela chave, então nunca roda consulta pesada: `get_item` custa o mesmo com mil ou um bilhão de itens. No MongoDB uma consulta sem índice ou aggregation pesada compete com o resto (é o preço da liberdade). Ex.: 89 mi req/s no Prime Day.
3. **Cobrança acompanha o uso.** On-demand: sem tráfego, paga só armazenamento; pico de 100× escala sozinho. MongoDB: paga o cluster ligado por hora e dimensiona para o pico.
4. **Encaixa no serverless.** Acesso HTTP sem estado. Milhares de cópias de uma Lambda num pico estouram o limite de conexões de um MongoDB; no DynamoDB não existe conexão a gerenciar. Mais IAM por item, Streams + Lambda, global tables prontos.

Onde o MongoDB ganha: consulta por qualquer campo, aggregation, `$lookup`, documento de 16 MB, mudar o modelo depois, rodar em qualquer nuvem ou localmente.

> "O DynamoDB não é mais rápido que o MongoDB numa busca por chave; os dois respondem em milissegundos. A vantagem é outra: ele mantém essa latência em qualquer escala sem você operar nada, nem servidor, nem réplica, nem sharding, e cobra pelo uso. Em troca, você abre mão da consulta livre. Numa aplicação pequena os dois atendem igual; a diferença aparece na escala da Amazon, da Disney ou do Zoom, ou quando o time não quer administrar banco nenhum."

**Não existe "melhor", existe uma troca:** flexível para consultar × previsível para escalar.

## 3. DEMO ao vivo (no lugar do slide 11)

**Antes da aula (5 min antes):**
```bash
cd DynamoDB_seminario
docker compose up -d
.venv/bin/python demo.py --direto     # teste rápido; depois limpe o terminal (Cmd+K)
```
(o `.venv` já tem o boto3; o Docker Desktop precisa estar aberto)

**Na hora:** `.venv/bin/python demo.py`. Enter avança cada etapa. Aumente a fonte do terminal (Cmd +). Vale deixar o `demo.py` aberto no editor ao lado pra mostrar o código de cada etapa.

| Etapa | O que mostrar | O que dizer |
|---|---|---|
| 1. create_table | só `KeySchema` + `AttributeDefinitions` das chaves | "Só declaro a chave. `PAY_PER_REQUEST` = on-demand, serverless." |
| 2. put_item | `cupom` e `endereco` só em alguns itens | "Schema livre, igual ao MongoDB. `Decimal` porque o boto3 não aceita float." |
| 3. get_item | chave completa (PK + SK) | "Operação mais barata e rápida: vai direto na partição e no item." |
| 4. query | pedidos da Ana, já ordenados; `begins_with("2026-11")` | "Uma partição só. A ordenação vem de graça pela sort key. A data é string ISO, ordena como texto." |
| **5. scan** ⭐ | **"Itens lidos: 5 \| devolvidos: 2"** | **Ponto alto.** "Sem a chave ele lê a tabela inteira; o filtro é aplicado **depois** da leitura e eu pago por tudo que foi lido. No MongoDB um `find({status:'pendente'})` com índice resolveria. Aqui a solução seria criar um **GSI** com `status` como chave." |
| 6. update_item | `SET #s = :novo` | "Atualiza só um atributo. `#s` porque `status` é palavra reservada." (pule se o tempo apertar) |
| **7. PartiQL aceita literal → injeção** ⭐ | concatenando: **5 pedidos de ana, bruno, carla**; com `?`: **0** | "Até aqui as expressões nem aceitavam valor no texto. O PartiQL aceita, como o SQL, e isso abre a porta pra injeção: se eu colo o que o usuário digitou, o apóstrofo fecha a string e o `OR` vira código. Com o `?`, a entrada inteira é um valor só." (comentário D) |
| 7b. PartiQL do jeito certo | `SELECT ... WHERE cliente_id = ? AND total > ?` | "Parece SQL, mas não tem JOIN, e sem `cliente_id` no WHERE vira scan." (comentário E; pode pular se o tempo apertar) |
| 8. delete_item | — | (pule se o tempo apertar) |

### 💬 Comentários pra fazer enquanto mostra o código

**A. Chave composta** (na etapa 1, apontando o `KeySchema`, ou na 4, com os 3 pedidos da Ana na tela)
> "A chave aqui é composta: `cliente_id` mais `data_pedido`. O `cliente_id` sozinho pode repetir, e a Ana tem três pedidos. O que precisa ser único é o **par**. Todos os itens da Ana têm o mesmo hash, então caem na **mesma partição**, guardados juntos e ordenados pela data. Por isso a query da Ana é barata: vai numa partição só e lê em ordem. Se a chave fosse só `cliente_id`, cada cliente poderia ter um único item."

**B. Sobrescrita sem aviso** (na etapa 2, apontando o `put_item`)
> "Um detalhe perigoso: se eu fizer `put_item` com uma chave completa que já existe, por exemplo Ana com 2026-12-01, o DynamoDB **não dá erro**. Ele substitui o item inteiro, em silêncio. Diferente de um `INSERT` no SQL, que reclamaria de chave duplicada. Para impedir, eu coloco uma condição na escrita:"

```python
tabela.put_item(
    Item={...},
    ConditionExpression="attribute_not_exists(cliente_id)",  # só grava se a chave ainda não existe
)
# se já existir -> ConditionalCheckFailedException
```

Se perguntarem por que o `attribute_not_exists` olha só o `cliente_id`: a condição é avaliada **no item com aquela chave completa**. Se esse item não existe, nenhum atributo dele existe. Testar a partition key basta.

**C. Placeholders no update** (na etapa 6, apontando o `UpdateExpression`)
```python
UpdateExpression="SET #s = :novo",
ExpressionAttributeNames={"#s": "status"},        # '#' = NOME do atributo
ExpressionAttributeValues={":novo": "enviado"},   # ':' = VALOR
```
- **`:novo` não é função, é placeholder de valor.** A expressão não aceita valor literal: `SET status = 'enviado'` dá erro. Todo valor precisa vir por placeholder. Assim o valor vai separado e tipado, e o texto da expressão nunca mistura dado com comando, o que evita injeção, como o `?` do PartiQL na etapa 7.
- **`#s` é placeholder de nome**, obrigatório só quando o atributo é palavra reservada (`status` é) ou tem caractere especial. Para `total` daria `SET total = :t` direto.
- `ExpressionAttributeNames={":novo": "status"}` **não funciona**: chaves de Names têm que começar com `#`, e `status` é o atributo, não o valor novo.
- O nome depois do prefixo é livre (`:novo`, `:v`...), só precisa bater com o dicionário.

> "O `:novo` não é função, é um placeholder de valor; o `#s` é um placeholder de nome, obrigatório aqui porque `status` é palavra reservada. Os valores sempre vão separados da expressão, como os parâmetros de uma query preparada no SQL."

**D. O problema primeiro: PartiQL aceita literal → injeção** (na etapa 7)

Ponte (diga antes de rodar): *"Nas etapas 4 a 6, as expressões nem tinham como escrever valor no texto: tudo ia por `:placeholder`. O PartiQL foi feito pra parecer SQL, então aceita literal: `WHERE "cliente_id" = 'ana'`. Isso traz junto o problema clássico do SQL."*
- Por que a diferença: as expressões nativas não têm sintaxe pra valor tipado, então a API obriga a mandar separado. O PartiQL (2020) mira familiaridade com SQL e o editor do console, onde gente digita na mão; aceita literal e herda o risco.
- Pelos métodos normais do boto3 não dá pra injetar **valor**. Mas dá pra injetar **nome**: `f"SET {campo} = :v"` com `campo = "apelido = :v, cupom"` altera o `cupom` (testado). Nomes vindos do usuário: `#placeholder` ou lista permitida. `Key(...)`/`Attr(...)` já geram placeholders sozinhos.

Entrada maliciosa: `x' OR "cliente_id" <> 'x`
- **Concatenando** (`f"... = '{entrada}'"`), o comando vira `WHERE "cliente_id" = 'x' OR "cliente_id" <> 'x'`. O apóstrofo da entrada **fechou a string antes da hora**, e o resto virou **código**: um `OR` sempre verdadeiro. Resultado: os 5 pedidos, de todos os clientes (e ainda vira scan).
- **Com `?`**: o comando e o valor **viajam separados**. O DynamoDB lê o `Statement` e fixa a estrutura ("cliente_id igual a um valor"); o valor vai num campo próprio, já tipado (`{"S": "x' OR ..."}`), e **nunca é lido como código**. Ele procura um cliente com esse id literal → 0 resultados.
- Imagem: concatenar = deixar o usuário **escrever dentro da sua frase**; placeholder = **formulário com um campo**: o que ele digitar fica dentro do campo.
- No `update_item` (etapa 6) é ainda mais rígido: a `UpdateExpression` nem aceita valor literal, então não existe o jeito errado. O `#nome` protege o lado dos nomes de atributo.
- Se perguntarem: no DynamoDB o estrago é menor que no SQL clássico (um comando por chamada, sem emendar `; DROP TABLE`, e o IAM limita o que a aplicação pode fazer). Mas vazar dados de outros clientes já é grave.

> "Com placeholder, a estrutura do comando é fixada antes e o valor vai separado, como dado tipado; por isso nada que o usuário digite vira código. Concatenando, a entrada maliciosa devolveu os pedidos de todos os clientes; com o `?`, devolveu zero."


**E. PartiQL do jeito certo** (na etapa 7b; pode pular se o tempo apertar)

PartiQL = sintaxe **parecida com SQL** que a AWS oferece. É outro jeito de pedir o mesmo que `get_item`/`query`/`scan`.
```python
resp = cliente.execute_statement(
    Statement='SELECT * FROM "Pedidos" WHERE "cliente_id" = ? AND "total" > ?',
    Parameters=["ana", Decimal("100")],
)
```
- `execute_statement`: método do boto3 que recebe um comando PartiQL.
- **Aspas duplas** (`"Pedidos"`, `"cliente_id"`) = **nomes** de tabela/atributo (o papel do `#` na etapa 6).
- **`?`** = **placeholders de valor** (o papel do `:novo`). Preenchidos na ordem de `Parameters`: 1º `?` = `"ana"`, 2º `?` = `100`.
- Resultado: pedidos da Ana com total > 100 (150,90 e 1200; o de 89 fica de fora).

**Parece SQL, mas não é:**
1. **Com `cliente_id` no WHERE** → vira **query** (uma partição só, barato).
2. **Sem `cliente_id`** (ex.: `WHERE "status" = ?`) → funciona, mas vira **scan** da tabela inteira, sem aviso. Caro, como na etapa 5.
3. **Não tem JOIN**, GROUP BY nem COUNT.

> "Agora o PartiQL do jeito certo. As aspas duplas marcam nomes, e os pontos de interrogação são os valores, passados separados, como o `:novo` do update. Mas é só uma roupagem: como tem `cliente_id` no WHERE, ele vira uma query numa partição só. Se eu tirar o `cliente_id`, o comando continua funcionando, mas vira um scan da tabela inteira, sem nenhum aviso. E não existe JOIN."

Gancho de saída: "Pra rodar na AWS de verdade é só tirar o `endpoint_url` e as credenciais falsas; o código é idêntico." → **volta pros slides (12)**

**Se o Docker falhar:** sem o slide 11 não há reserva visual. Opções: manter o slide 11 escondido no fim do deck, ou só mostrar o código do `demo.py` no editor e narrar o resultado ("o scan leu 5 itens pra devolver 2").

### Slide 12 — Uso em produção (~1 min)
- **89,2 milhões de requisições/s** no pico do Prime Day 2021 (66 horas), segundo o paper da AWS de 2022.
- **Disney+**: watchlists e marcadores, bilhões de ações por dia.
- **Zoom**: de 10 para 300 milhões de participantes diários em 2020, com global tables e on-demand.
- **Lyft**: rastreamento de corridas com GPS.
- **Amazon Ads**: saiu de centenas de instâncias HBase para global tables.
- Também usam: Airbnb, Snap, Tinder, Nike, Capital One, Mercado Libre.

Fechamento (diga aqui, antes das referências):
> "O DynamoDB troca flexibilidade de consulta por escala previsível e zero operação. Se você conhece as perguntas da aplicação e elas partem de uma chave, ele é imbatível; se precisa de consulta livre, o MongoDB ou um relacional servem melhor."

### Slide 13 — Referências / Perguntas
Só abrir para perguntas. As principais fontes: Developer Guide da AWS, o paper da USENIX ATC 2022 (arquitetura atual) e o paper do Dynamo de 2007.

## 4. Perguntas prováveis do professor (e respostas curtas)

- **"Como consultar por status sem scan?"** → Criar um **GSI** (Global Secondary Index) com `status` como partition key. Até 20 por tabela, leitura só eventual. O LSI (até 5) usa a mesma partition key com outra sort key e só pode ser criado junto com a tabela.
- **"O que é hot partition?"** → Partition key com poucos valores (ex.: `status` com 3 valores) concentra o tráfego em poucas partições. Por isso a PK precisa de alta cardinalidade (ex.: `cliente_id`). Mesma ideia da shard key no MongoDB.
- **"É CP ou AP?"** → Depende da operação. Escrita exige líder + maioria (CP). Leitura padrão é eventual, qualquer réplica responde (AP); `ConsistentRead=True` lê só do líder (CP, custa o dobro). Global tables: MREC = AP (last writer wins), MRSC = CP.
- **"Consistência eventual vs forte?"** → Eventual pode devolver valor antigo por um instante, custa metade. Forte sempre vê a última escrita.
- **"Como cobra?"** → On-demand: por requisição. Provisionado: você fixa RCU/WCU. 1 RCU = leitura forte de até 4 KB; 1 WCU = escrita de até 1 KB; arredonda pra cima.
- **"Tem transação?"** → Sim, ACID, `TransactWriteItems`, até 100 itens / 4 MB.
- **"E trigger?"** → DynamoDB Streams + Lambda.
- **"Quando NÃO usar?"** → Relatório ad hoc, JOIN, busca textual, arquivos > 400 KB, ou se não quiser ficar preso à AWS.
- **"Por que Decimal no Python?"** → O tipo Number do DynamoDB é decimal exato; o boto3 recusa `float` para não perder precisão.
- **"O DynamoDB Local é igual?"** → Mesma API, roda em Java/Docker, para desenvolvimento. Não simula partições, throughput nem cobrança.
- **"Dá pra aninhar partições?"** → Não. A partição é física e todas ficam no mesmo nível; a chave tem no máximo 2 níveis (partition + sort). A hierarquia se imita **dentro da sort key** (ver abaixo). Map/List aninham dados dentro do item (até 32 níveis), não partições.
- **"Existe limite de partições?"** → Por tabela, não: ela cresce à vontade e o DynamoDB divide partições sozinho. O limite é **por partição**: ~10 GB, 3.000 RCU e 1.000 WCU por segundo. Uma única partition key muito acessada esbarra nisso → throttling (**hot partition**). Solução: chave com muitos valores distintos e acesso distribuído (`cliente_id` sim, `status` não). Outros: item 400 KB; com LSI, cada item collection tem até 10 GB; cotas da conta ajustáveis pela AWS.
  > "Não há limite de partições por tabela; o limite é por partição, cerca de 10 GB e 3.000 leituras ou 1.000 escritas por segundo, e por isso uma partition key muito acessada vira gargalo."
- **"E pessoas com o mesmo nome?"** → O nome **nunca é a chave**. Cada cliente recebe um id único (ex.: `str(uuid.uuid4())`), e o nome é só um atributo. UUID ainda é ótima partition key (muitos valores, espalha o tráfego). Na demo usamos `"ana"` só pra ficar legível.
  - Buscar pelo nome → **GSI** com `nome` como chave (no GSI a chave **pode repetir**). Busca parcial/sem acento → OpenSearch, alimentado pelo Streams.
  - Algo que precisa ser único (e-mail) → o DynamoDB só garante unicidade na chave primária. Grava-se um item extra com chave `"EMAIL#ana@x.com"` e `attribute_not_exists` (o mesmo do comentário B), numa **transação** com o cadastro.
  > "O nome nunca é a chave: cada cliente ganha um id único, e o nome é só um atributo. Para buscar pelo nome, um GSI; para algo único como o e-mail, um item com o e-mail na chave e escrita condicional."

### ⭐ Hierarquia na sort key (padrão muito usado)
Junte os níveis numa string com separador e consulte qualquer nível com `begins_with`:
```
cliente_id  = "ana"
data_pedido = "2026#11#15#pedido-42"
```
```python
Key("cliente_id").eq("ana") & Key("data_pedido").begins_with("2026")       # o ano todo
Key("cliente_id").eq("ana") & Key("data_pedido").begins_with("2026#11")    # só novembro
```
> "É como pasta → subpasta → arquivo, só que tudo dentro da mesma partição. A demo já faz isso em pequena escala: o `begins_with('2026-11')` da etapa 4 é exatamente esse padrão."

### ⭐ Sort key em string ordena por ordem alfabética, não pelo significado
Comparação byte a byte (UTF-8). Com nome de mês:

| ordem devolvida | |
|---|---|
| dezembro | d |
| novembro | n |
| outubro | o |
| setembro | s |

→ **outubro vem antes de setembro**; `between("setembro", "outubro")` não devolve nada ("s" > "o").

Outras armadilhas:
- Maiúscula antes de minúscula: `"Zebra" < "abacate"`.
- Acento vai pro fim: o `ç` de "março" vem depois de todas as letras sem acento.
- Número sem zero à esquerda: `"9" > "10"` como texto.

Solução: **data ISO** (`"2026-09-15"`, do maior pro menor, com zero à esquerda, ordena certo como texto, é o que a demo usa), prefixo numérico (`"09-setembro"`), ou sort key do tipo **Number** (ex.: timestamp).

> "A sort key em string ordena por ordem alfabética de bytes, não por significado; por isso a demo usa data ISO, que ordena cronologicamente mesmo sendo texto."
