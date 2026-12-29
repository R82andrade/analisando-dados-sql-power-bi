# Analisando Dados com SQL Analytics e Power BI

Projeto da formação **Power BI Analyst** da [DIO](https://www.dio.me/), desenvolvido por **Rodrigo Andrade** ([github.com/R82andrade](https://github.com/R82andrade)).

O projeto junta as duas frentes do desafio:

1. **SQL Analytics** — 55 consultas analíticas em T-SQL sobre a base de exemplo **AdventureWorksLT** (schema `saleslt`), pensadas para execução no **Azure SQL** e conexão posterior ao Power BI.
2. **Dashboard de vendas no Power BI** — relatório em três páginas sobre a amostra **Financial Sample** fornecida no curso, com visão geral, evolução mensal e distribuição geográfica/rentabilidade.

## Objetivo

Praticar o fluxo completo de análise de dados: consultar uma base relacional com SQL (agrupamentos, rankings, margens, recortes por categoria, cliente, mês e ano), transformar os resultados em visualizações claras no Power BI e extrair leituras de negócio a partir dos números — onde a empresa vende, onde lucra e onde perde dinheiro.

## Bases de dados

| Base | Uso no projeto | Origem |
| --- | --- | --- |
| AdventureWorksLT (schema `saleslt`) | 55 consultas SQL: clientes, produtos, categorias, pedidos e itens de pedido | Base de exemplo do Azure SQL indicada no enunciado |
| Financial Sample | Dashboard de vendas em três páginas | Amostra do curso (700 registros, set/2013 a dez/2014), em [`dados/Financial Sample.xlsx`](dados/Financial%20Sample.xlsx) |

A Financial Sample traz, por registro: segmento, país, produto, faixa de desconto, unidades vendidas, preços, vendas brutas, descontos, vendas líquidas, custo (COGS), lucro e data. São 5 segmentos, 5 países e 6 produtos.

## Ferramentas

- **Azure SQL / T-SQL** — consultas analíticas ([`consultas.sql`](consultas.sql))
- **Power BI** — modelagem e visualização do relatório de vendas
- **Python (pandas + matplotlib)** — conferência dos números e geração das prévias das páginas ([`analise_dashboard.py`](analise_dashboard.py)), para garantir que cada valor exibido bate com a base

## Estrutura do repositório

```
.
├── README.md                  # este arquivo
├── consultas.sql              # 55 consultas T-SQL numeradas e comentadas
├── analise_dashboard.py       # cálculo dos indicadores e geração das páginas 1 e 2
├── dados/
│   └── Financial Sample.xlsx  # amostra de vendas do curso
└── imagens/
    ├── 01_visao_geral.png
    ├── 02_analise_temporal.png
    └── 03_analise_geografica.png
```

## Principais descobertas (Financial Sample)

Números calculados diretamente da base (700 registros, set/2013 a dez/2014):

- **Vendas totais de US$ 118,7 milhões** e **lucro de US$ 16,9 milhões**, margem de **14,2%**, com **1,126 milhão de unidades** vendidas.
- O segmento **Government** concentra o resultado: US$ 52,5 mi em vendas (44,2% do total) e US$ 11,39 mi de lucro — **65,0% de todo o lucro positivo**.
- **Enterprise** é o alerta do relatório: vende US$ 19,6 mi (terceiro maior segmento) e fecha com **prejuízo de US$ 0,61 mi**, o único segmento negativo.
- **Channel Partners** vende pouco (US$ 1,8 mi), mas tem a melhor margem entre os segmentos: US$ 1,32 mi de lucro, cerca de **73%** sobre as vendas. Midmarket também é eficiente: US$ 0,66 mi de lucro sobre US$ 2,38 mi de vendas (**27,7%**).
- O produto **Paseo** lidera as vendas com US$ 33,0 mi (27,8% do total); a melhor margem por produto é do **Amarilla (15,9%)** e a menor, do **Velo (12,6%)**.
- **Outubro e dezembro de 2014** são os picos: US$ 12,4 mi e US$ 12,0 mi em vendas — juntos, **26,4% das vendas de 2014**. O maior lucro mensal é o de dez/2014 (**US$ 2,03 mi**). A margem mensal oscila de **10,5%** (nov/2013) a **17,8%** (out/2013).
- Geograficamente as vendas são equilibradas (EUA US$ 25,0 mi; Canadá US$ 24,9 mi; França US$ 24,4 mi; Alemanha US$ 23,5 mi; México US$ 20,9 mi), mas a rentabilidade não: **Alemanha (15,7%) e França (15,5%)** têm as melhores margens, enquanto os **EUA, líderes em vendas, têm a menor margem (12,0%)**.
- Desconto alto corrói o resultado: os registros com faixa de desconto **High** têm margem de apenas **9,1%**, contra **17,9%** nos de desconto **Low** — leitura que ajuda a explicar o prejuízo do segmento Enterprise.

## O dashboard

### Página 1 — Visão geral de vendas e lucro

![Visão geral de vendas e lucro](imagens/01_visao_geral.png)

KPIs do período e os recortes por segmento e produto. A leitura central é o contraste entre Government (lidera vendas e lucro) e Enterprise (vende muito e perde dinheiro), além da margem por produto, liderada pelo Amarilla.

### Página 2 — Evolução mensal: vendas e lucro

![Evolução mensal de vendas e lucro](imagens/02_analise_temporal.png)

Vendas, lucro e margem mês a mês. Os picos de out/2014 e dez/2014 aparecem nas vendas e no lucro, mas a margem não acompanha sempre: vender mais em um mês não garante lucrar proporcionalmente mais. Atenção à base: 2013 só contém setembro a dezembro, então a comparação anual direta não é válida.

### Página 3 — Distribuição geográfica e rentabilidade

![Distribuição geográfica e rentabilidade](imagens/03_analise_geografica.png)

Mapas de vendas/unidades e de lucro por país, com o lucro por segmento em pizza (apenas parcelas positivas) e em barras (incluindo o prejuízo do Enterprise). Os países vendem valores parecidos; quem separa o resultado é a margem de cada um e o peso do segmento Government.

## As 55 consultas SQL

O arquivo [`consultas.sql`](consultas.sql) traz as 55 análises pedidas no enunciado, numeradas e comentadas em português, sobre o schema `saleslt` da AdventureWorksLT (`Customer`, `Product`, `ProductCategory`, `SalesOrderHeader`, `SalesOrderDetail`, `Address`). Os temas incluem:

- clientes por empresa, pedidos por cliente e clientes com maior/menor valor de compra (total, médio, por ano, por categoria e por mês);
- produtos por categoria, mais vendidos, maior/menor quantidade e valor de venda (geral, por categoria e por mês);
- margem de lucro absoluta e percentual por produto;
- pedidos por status, por data (pedido, vencimento e envio) e agrupados por mês/ano;
- produtos por faixa de preço e categorias com maior/menor valor de venda.

Observação: a AdventureWorksLT não possui tabela de estoque. Nas consultas 22 e 23 isso está documentado, com a versão para a base AdventureWorks completa (`Production.ProductInventory`) e uma alternativa executável na LT, rotulada honestamente.

## Como reproduzir

**Consultas SQL**

1. Crie um banco Azure SQL com a base de exemplo AdventureWorksLT (ou restaure a AdventureWorksLT em um SQL Server local).
2. Abra [`consultas.sql`](consultas.sql) no Azure Data Studio, SSMS ou no editor de consultas do portal do Azure e execute as consultas na ordem.
3. No Power BI Desktop, use **Obter dados → Banco de dados SQL do Azure**, informe servidor e banco, e importe as tabelas do schema `saleslt` (ou cole cada consulta como consulta nativa) para montar as visualizações equivalentes.

**Dashboard Financial Sample**

1. No Power BI Desktop, importe [`dados/Financial Sample.xlsx`](dados/Financial%20Sample.xlsx).
2. Crie as medidas de vendas (`SUM(Sales)`), lucro (`SUM(Profit)`) e margem (`DIVIDE([Lucro], [Vendas])`).
3. Monte as três páginas seguindo as imagens acima: cartões de KPI e barras por segmento/produto; colunas e linhas mensais; mapas por país e lucro por segmento.
4. Para conferir os números fora do Power BI: `pip install pandas matplotlib openpyxl` e `python3 analise_dashboard.py` — o script recalcula os indicadores e regenera as páginas 1 e 2.

## Autor

**Rodrigo Andrade** — desenvolvedor Python júnior em transição para dados e BI.
GitHub: [github.com/R82andrade](https://github.com/R82andrade)
