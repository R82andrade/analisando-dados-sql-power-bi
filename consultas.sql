/* ============================================================================
   Projeto DIO: Analisando Dados com SQL Analytics e Power BI
   Autor: Rodrigo Andrade (github.com/R82andrade)
   Arquivo: consultas.sql

   BASE DE DADOS
   -------------
   AdventureWorksLT (versão "light" da base de exemplo AdventureWorks),
   hospedada no Azure SQL Database. Todas as tabelas usadas aqui ficam no
   schema saleslt:

     saleslt.Customer           -> clientes (CustomerID, CompanyName,
                                   FirstName, LastName, EmailAddress, Phone)
     saleslt.Product            -> produtos (ProductID, Name, ProductNumber,
                                   Color, StandardCost, ListPrice, Size,
                                   Weight, ProductCategoryID, SellStartDate,
                                   SellEndDate, DiscontinuedDate)
     saleslt.ProductCategory    -> categorias (ProductCategoryID,
                                   ParentProductCategoryID, Name)
     saleslt.SalesOrderHeader   -> cabeçalho do pedido (SalesOrderID,
                                   OrderDate, DueDate, ShipDate, Status,
                                   CustomerID, ShipToAddressID,
                                   BillToAddressID, SubTotal, TaxAmt,
                                   Freight, TotalDue)
     saleslt.SalesOrderDetail   -> itens do pedido (SalesOrderID,
                                   SalesOrderDetailID, OrderQty, ProductID,
                                   UnitPrice, UnitPriceDiscount, LineTotal)
     saleslt.Address            -> endereços (AddressID, AddressLine1,
                                   AddressLine2, City, StateProvince,
                                   CountryRegion, PostalCode)

   Observações importantes:
   - A AdventureWorksLT NÃO possui tabela de estoque/inventário. As
     consultas 22 e 23 documentam isso, trazem a versão para a base
     AdventureWorks completa comentada e uma alternativa executável na LT
     claramente rotulada como proxy de giro (não é estoque).
   - TotalDue é o valor do pedido inteiro (com impostos e frete) e fica no
     cabeçalho. LineTotal é o valor de cada item. Por isso, recortes por
     produto/categoria usam LineTotal (para não duplicar o TotalDue entre
     itens/categorias) e recortes por cliente/pedido usam TotalDue.
   - Status do pedido (código da base): 1 = Em processamento,
     2 = Aprovado, 3 = Em espera (backorder), 4 = Rejeitado,
     5 = Enviado, 6 = Cancelado.
   - CompanyName pode ser nulo para clientes pessoa física; nesses casos o
     nome exibido é FirstName + LastName.

   COMO EXECUTAR NO AZURE SQL
   --------------------------
   1. No portal do Azure, abra o banco AdventureWorksLT criado para o
      projeto e confira o nome do servidor (algo como
      <servidor>.database.windows.net) e do banco de dados.
   2. Conecte com o Azure Data Studio, o SQL Server Management Studio
      (SSMS) ou o Query editor do portal, usando o login de administrador
      SQL definido na criação do banco. Se o firewall bloquear, libere o
      IP do seu computador em "Firewalls e redes virtuais" do servidor.
   3. Selecione o banco AdventureWorksLT, cole uma consulta por vez
      (ou o arquivo inteiro) e execute (F5 / Run). Cada consulta é
      independente e termina com ponto e vírgula.

   COMO CONECTAR AO POWER BI
   -------------------------
   1. No Power BI Desktop: Obter dados > Banco de dados do Azure SQL.
   2. Informe o servidor e o banco de dados; em "Opções avançadas" é
      possível colar uma destas consultas como instrução SQL nativa.
   3. Escolha Importar (cópia dos dados, ideal para este projeto) ou
      DirectQuery (consulta direta ao Azure SQL a cada interação).
   4. Autentique com o mesmo login usado no Azure SQL e carregue as
      tabelas/consultas para montar os visuais do dashboard.

   CONVENÇÕES DESTE ARQUIVO
   ------------------------
   - 55 consultas numeradas de 01 a 55, comentadas em português.
   - TOP (10) nos rankings em que só os primeiros colocados interessam.
   - Aliases em português entre colchetes, prontos para virar nomes de
     campos no Power BI.
   - Quando o pedido é "o maior/menor dentro de cada grupo" (por categoria,
     por mês, por ano), usa-se ROW_NUMBER() OVER (PARTITION BY ...).
     Quando é um ranking geral agrupado, usa-se GROUP BY simples. A
     interpretação adotada está escrita no comentário de cada consulta.
   - Nas consultas de "menor", em geral entram apenas registros com
     movimento (quem comprou/vendeu ao menos uma vez); quando isso muda a
     leitura, o comentário avisa. Empates são desfeitos por nome/ID para o
     resultado ser estável entre execuções.
   ============================================================================ */


/* ----------------------------------------------------------------------------
   01 - Contagem de clientes por empresa
   Interpretação: quantos registros de cliente existem para cada CompanyName.
   Clientes sem empresa (pessoa física) caem no grupo "(sem empresa)".
   ---------------------------------------------------------------------------- */
SELECT
    COALESCE(c.CompanyName, N'(sem empresa / pessoa física)') AS [Empresa],
    COUNT(*) AS [Quantidade de Clientes]
FROM saleslt.Customer AS c
GROUP BY c.CompanyName
ORDER BY [Quantidade de Clientes] DESC, [Empresa] ASC;


/* ----------------------------------------------------------------------------
   02 - Produtos por categoria
   Interpretação: quantidade de produtos cadastrados em cada categoria.
   LEFT JOIN para não esconder produtos sem categoria (ProductCategoryID
   nulo), agrupados como "(sem categoria)".
   ---------------------------------------------------------------------------- */
SELECT
    COALESCE(pc.Name, N'(sem categoria)') AS [Categoria],
    COUNT(*) AS [Quantidade de Produtos]
FROM saleslt.Product AS p
LEFT JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.Name
ORDER BY [Quantidade de Produtos] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   03 - Produtos mais vendidos
   Interpretação: ranking dos 10 produtos com maior quantidade total vendida
   (soma de OrderQty nos itens de pedido).
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    SUM(sod.OrderQty) AS [Quantidade Vendida],
    COUNT(DISTINCT sod.SalesOrderID) AS [Pedidos com o Produto]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Quantidade Vendida] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   04 - Pedidos por cliente
   Interpretação: lista completa de clientes que já fizeram pedido, com a
   quantidade de pedidos de cada um, do maior para o menor.
   ---------------------------------------------------------------------------- */
SELECT
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total dos Pedidos]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Quantidade de Pedidos] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   05 - Pedidos por status
   Interpretação: quantidade de pedidos em cada status, com a descrição do
   código e o valor total envolvido.
   ---------------------------------------------------------------------------- */
SELECT
    soh.Status AS [Código do Status],
    CASE soh.Status
        WHEN 1 THEN N'Em processamento'
        WHEN 2 THEN N'Aprovado'
        WHEN 3 THEN N'Em espera (backorder)'
        WHEN 4 THEN N'Rejeitado'
        WHEN 5 THEN N'Enviado'
        WHEN 6 THEN N'Cancelado'
        ELSE N'Outro'
    END AS [Status],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY soh.Status
ORDER BY [Quantidade de Pedidos] DESC, [Código do Status] ASC;


/* ----------------------------------------------------------------------------
   06 - Produtos com maior valor de venda
   Interpretação: ranking dos 10 produtos com maior receita de itens
   (soma de LineTotal), independentemente da quantidade vendida.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda],
    SUM(sod.OrderQty) AS [Quantidade Vendida]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Valor Total de Venda] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   07 - Maior quantidade vendida (soma de OrderQty)
   Interpretação: os 10 produtos com maior soma de OrderQty. É o mesmo
   critério da consulta 03, aqui isolado como "maior quantidade" e com o
   preço médio praticado para contexto.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    SUM(sod.OrderQty) AS [Quantidade Total Vendida],
    ROUND(AVG(sod.UnitPrice), 2) AS [Preço Médio de Venda]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Quantidade Total Vendida] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   08 - Pedidos por produto e local de envio
   Interpretação: para cada produto, quantos pedidos foram enviados para
   cada cidade/país. O endereço de envio vem de ShipToAddressID do
   cabeçalho ligado a saleslt.Address.
   ---------------------------------------------------------------------------- */
SELECT
    p.Name AS [Produto],
    a.City AS [Cidade de Envio],
    a.StateProvince AS [Estado/Província],
    a.CountryRegion AS [País],
    COUNT(DISTINCT soh.SalesOrderID) AS [Quantidade de Pedidos],
    SUM(sod.OrderQty) AS [Quantidade Enviada]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.SalesOrderHeader AS soh
    ON soh.SalesOrderID = sod.SalesOrderID
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.Address AS a
    ON a.AddressID = soh.ShipToAddressID
GROUP BY p.Name, a.City, a.StateProvince, a.CountryRegion
ORDER BY [Quantidade de Pedidos] DESC, [Produto] ASC, [Cidade de Envio] ASC;


/* ----------------------------------------------------------------------------
   09 - Clientes com maior número de registros
   Interpretação: como saleslt.Customer guarda uma linha por cliente, aqui
   "registros" são as linhas de itens de pedido (SalesOrderDetail) ligadas
   ao cliente. Ranking dos 10 clientes com mais itens registrados.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Registros de Itens],
    COUNT(DISTINCT soh.SalesOrderID) AS [Quantidade de Pedidos]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Registros de Itens] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   10 - Produtos por categoria e preço médio
   Interpretação: por categoria, quantidade de produtos e preço médio de
   tabela (ListPrice), além do menor e do maior preço da categoria.
   ---------------------------------------------------------------------------- */
SELECT
    COALESCE(pc.Name, N'(sem categoria)') AS [Categoria],
    COUNT(*) AS [Quantidade de Produtos],
    ROUND(AVG(p.ListPrice), 2) AS [Preço Médio],
    ROUND(MIN(p.ListPrice), 2) AS [Menor Preço],
    ROUND(MAX(p.ListPrice), 2) AS [Maior Preço]
FROM saleslt.Product AS p
LEFT JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.Name
ORDER BY [Preço Médio] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   11 - Categorias com maior número de produtos
   Interpretação: ranking das 10 categorias com mais produtos cadastrados
   (somente produtos que têm categoria).
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    pc.ProductCategoryID AS [Código da Categoria],
    pc.Name AS [Categoria],
    COUNT(*) AS [Quantidade de Produtos]
FROM saleslt.Product AS p
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.ProductCategoryID, pc.Name
ORDER BY [Quantidade de Produtos] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   12 - Produtos mais caros por categoria
   Interpretação: o produto de maior ListPrice dentro de cada categoria
   (um por categoria), usando ROW_NUMBER() particionado por categoria.
   ---------------------------------------------------------------------------- */
WITH ProdutosRanqueados AS
(
    SELECT
        COALESCE(pc.Name, N'(sem categoria)') AS Categoria,
        p.ProductID,
        p.Name AS Produto,
        p.ListPrice,
        ROW_NUMBER() OVER
        (
            PARTITION BY p.ProductCategoryID
            ORDER BY p.ListPrice DESC, p.Name ASC
        ) AS Posicao
    FROM saleslt.Product AS p
    LEFT JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
)
SELECT
    Categoria AS [Categoria],
    ProductID AS [Código do Produto],
    Produto AS [Produto Mais Caro],
    ROUND(ListPrice, 2) AS [Preço de Tabela]
FROM ProdutosRanqueados
WHERE Posicao = 1
ORDER BY [Preço de Tabela] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   13 - Produtos por faixa de preço (CASE)
   Interpretação: produtos agrupados em faixas de ListPrice definidas com
   CASE, com a quantidade e o preço médio de cada faixa. A coluna de ordem
   garante a exibição da faixa mais barata para a mais cara.
   ---------------------------------------------------------------------------- */
SELECT
    CASE
        WHEN p.ListPrice < 100 THEN N'Até 100'
        WHEN p.ListPrice < 500 THEN N'De 100 a 500'
        WHEN p.ListPrice < 1000 THEN N'De 500 a 1.000'
        WHEN p.ListPrice < 2000 THEN N'De 1.000 a 2.000'
        ELSE N'Acima de 2.000'
    END AS [Faixa de Preço],
    COUNT(*) AS [Quantidade de Produtos],
    ROUND(AVG(p.ListPrice), 2) AS [Preço Médio da Faixa]
FROM saleslt.Product AS p
GROUP BY
    CASE
        WHEN p.ListPrice < 100 THEN N'Até 100'
        WHEN p.ListPrice < 500 THEN N'De 100 a 500'
        WHEN p.ListPrice < 1000 THEN N'De 500 a 1.000'
        WHEN p.ListPrice < 2000 THEN N'De 1.000 a 2.000'
        ELSE N'Acima de 2.000'
    END,
    CASE
        WHEN p.ListPrice < 100 THEN 1
        WHEN p.ListPrice < 500 THEN 2
        WHEN p.ListPrice < 1000 THEN 3
        WHEN p.ListPrice < 2000 THEN 4
        ELSE 5
    END
ORDER BY
    CASE
        WHEN MIN(p.ListPrice) < 100 THEN 1
        WHEN MIN(p.ListPrice) < 500 THEN 2
        WHEN MIN(p.ListPrice) < 1000 THEN 3
        WHEN MIN(p.ListPrice) < 2000 THEN 4
        ELSE 5
    END;


/* ----------------------------------------------------------------------------
   14 - Maior margem de lucro (ListPrice - StandardCost)
   Interpretação: os 10 produtos com maior margem bruta unitária em valor
   (preço de tabela menos custo padrão).
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    ROUND(p.StandardCost, 2) AS [Custo Padrão],
    ROUND(p.ListPrice, 2) AS [Preço de Tabela],
    ROUND(p.ListPrice - p.StandardCost, 2) AS [Margem de Lucro]
FROM saleslt.Product AS p
ORDER BY [Margem de Lucro] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   15 - Clientes com mais pedidos
   Interpretação: ranking dos 10 clientes com maior quantidade de pedidos
   (contagem de linhas em SalesOrderHeader).
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Quantidade de Pedidos]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Quantidade de Pedidos] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   16 - Clientes com maior valor total (soma de TotalDue)
   Interpretação: ranking dos 10 clientes que mais gastaram no total,
   somando o TotalDue de todos os pedidos de cada um.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total Comprado]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Valor Total Comprado] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   17 - Pedidos por data de envio
   Interpretação: quantidade de pedidos agrupada pela data de envio
   (ShipDate, só a data). Pedidos ainda sem envio (ShipDate nulo) ficam
   fora; a quantidade deles aparece na consulta 05 pelo status.
   ---------------------------------------------------------------------------- */
SELECT
    CAST(soh.ShipDate AS date) AS [Data de Envio],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total]
FROM saleslt.SalesOrderHeader AS soh
WHERE soh.ShipDate IS NOT NULL
GROUP BY CAST(soh.ShipDate AS date)
ORDER BY [Data de Envio] ASC;


/* ----------------------------------------------------------------------------
   18 - Pedidos por data de vencimento
   Interpretação: quantidade de pedidos agrupada pela data de vencimento
   (DueDate, só a data).
   ---------------------------------------------------------------------------- */
SELECT
    CAST(soh.DueDate AS date) AS [Data de Vencimento],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY CAST(soh.DueDate AS date)
ORDER BY [Data de Vencimento] ASC;


/* ----------------------------------------------------------------------------
   19 - Pedidos por data do pedido
   Interpretação: quantidade de pedidos agrupada pela data em que o pedido
   foi feito (OrderDate, só a data).
   ---------------------------------------------------------------------------- */
SELECT
    CAST(soh.OrderDate AS date) AS [Data do Pedido],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY CAST(soh.OrderDate AS date)
ORDER BY [Data do Pedido] ASC;


/* ----------------------------------------------------------------------------
   20 - Pedidos por mês/ano
   Interpretação: quantidade e valor dos pedidos por mês e ano de OrderDate.
   A coluna "Mês de Referência" (primeiro dia do mês) facilita montar o
   eixo de tempo no Power BI.
   ---------------------------------------------------------------------------- */
SELECT
    YEAR(soh.OrderDate) AS [Ano],
    MONTH(soh.OrderDate) AS [Mês],
    DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) AS [Mês de Referência],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   21 - Pedidos por status e valor total
   Interpretação: por status, quantidade de pedidos e soma de TotalDue,
   ordenado pelo valor total (a consulta 05 ordena pela quantidade).
   ---------------------------------------------------------------------------- */
SELECT
    soh.Status AS [Código do Status],
    CASE soh.Status
        WHEN 1 THEN N'Em processamento'
        WHEN 2 THEN N'Aprovado'
        WHEN 3 THEN N'Em espera (backorder)'
        WHEN 4 THEN N'Rejeitado'
        WHEN 5 THEN N'Enviado'
        WHEN 6 THEN N'Cancelado'
        ELSE N'Outro'
    END AS [Status],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total],
    ROUND(AVG(soh.TotalDue), 2) AS [Valor Médio do Pedido]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY soh.Status
ORDER BY [Valor Total] DESC, [Código do Status] ASC;


/* ----------------------------------------------------------------------------
   22 - Produtos com maior quantidade em estoque
   ATENÇÃO: a AdventureWorksLT NÃO tem tabela de estoque/inventário, então
   esta pergunta não pode ser respondida com os dados da LT. Não existe
   coluna de quantidade em estoque em saleslt.Product nem em outra tabela
   do schema saleslt.

   Versão para a base AdventureWorks COMPLETA (não executa na LT), onde o
   estoque fica em Production.ProductInventory, uma linha por produto e
   localização:

     -- SELECT TOP (10)
     --     p.ProductID AS [Código do Produto],
     --     p.Name AS [Produto],
     --     SUM(pi.Quantity) AS [Quantidade em Estoque]
     -- FROM Production.Product AS p
     -- INNER JOIN Production.ProductInventory AS pi
     --     ON pi.ProductID = p.ProductID
     -- GROUP BY p.ProductID, p.Name
     -- ORDER BY [Quantidade em Estoque] DESC, [Produto] ASC;

   Alternativa executável na LT (PROXY DE GIRO, NÃO É ESTOQUE): produtos
   cadastrados que nunca venderam. São candidatos a estoque parado/encalhe,
   mas a LT não permite saber quantas unidades existem. Rotulado assim de
   propósito para não confundir giro com estoque no dashboard.
   ---------------------------------------------------------------------------- */
SELECT
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto Sem Nenhuma Venda (proxy, não é estoque)],
    ROUND(p.ListPrice, 2) AS [Preço de Tabela],
    CAST(p.SellStartDate AS date) AS [Início das Vendas]
FROM saleslt.Product AS p
LEFT JOIN saleslt.SalesOrderDetail AS sod
    ON sod.ProductID = p.ProductID
WHERE sod.ProductID IS NULL
ORDER BY [Início das Vendas] ASC, [Produto Sem Nenhuma Venda (proxy, não é estoque)] ASC;


/* ----------------------------------------------------------------------------
   23 - Produtos com menor quantidade em estoque
   ATENÇÃO: mesma limitação da consulta 22: a AdventureWorksLT não tem
   tabela de estoque/inventário.

   Versão para a base AdventureWorks COMPLETA (não executa na LT):

     -- SELECT TOP (10)
     --     p.ProductID AS [Código do Produto],
     --     p.Name AS [Produto],
     --     SUM(pi.Quantity) AS [Quantidade em Estoque]
     -- FROM Production.Product AS p
     -- INNER JOIN Production.ProductInventory AS pi
     --     ON pi.ProductID = p.ProductID
     -- GROUP BY p.ProductID, p.Name
     -- ORDER BY [Quantidade em Estoque] ASC, [Produto] ASC;

   Alternativa executável na LT (PROXY DE GIRO, NÃO É ESTOQUE): produtos de
   maior giro (maior quantidade vendida). Se o estoque inicial fosse
   parecido entre produtos, os de maior giro tenderiam a ter menos unidades
   restantes, mas essa premissa não pode ser conferida na LT; portanto isto
   é apenas um indicador de giro para priorizar reposição, nunca a
   quantidade em estoque.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto de Maior Giro (proxy, não é estoque)],
    SUM(sod.OrderQty) AS [Quantidade Vendida],
    COUNT(DISTINCT sod.SalesOrderID) AS [Pedidos com o Produto]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Quantidade Vendida] DESC, [Produto de Maior Giro (proxy, não é estoque)] ASC;


/* ----------------------------------------------------------------------------
   24 - Produtos com maior número de vendas
   Interpretação: "número de vendas" aqui é em quantos pedidos diferentes o
   produto apareceu (não a quantidade de unidades, que é a consulta 07).
   Ranking dos 10 produtos presentes em mais pedidos.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    COUNT(DISTINCT sod.SalesOrderID) AS [Número de Vendas (pedidos)],
    COUNT(*) AS [Linhas de Item],
    SUM(sod.OrderQty) AS [Quantidade Vendida]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Número de Vendas (pedidos)] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   25 - Produtos com menor número de vendas
   Interpretação: os 10 produtos que apareceram em menos pedidos, entre os
   que venderam ao menos uma vez. Produtos com zero vendas são os da
   consulta 22 e ficam fora daqui para o ranking não ser só empates em zero.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    COUNT(DISTINCT sod.SalesOrderID) AS [Número de Vendas (pedidos)],
    SUM(sod.OrderQty) AS [Quantidade Vendida]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
GROUP BY p.ProductID, p.Name
ORDER BY [Número de Vendas (pedidos)] ASC, [Quantidade Vendida] ASC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   26 - Clientes com maior valor médio de pedido
   Interpretação: os 10 clientes com maior média de TotalDue por pedido.
   A quantidade de pedidos vai junto porque média alta com um pedido só
   deve ser lida com cautela.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(AVG(soh.TotalDue), 2) AS [Valor Médio do Pedido],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total Comprado]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Valor Médio do Pedido] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   27 - Clientes com menor valor médio de pedido
   Interpretação: os 10 clientes com menor média de TotalDue por pedido,
   entre os que fizeram ao menos um pedido.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(AVG(soh.TotalDue), 2) AS [Valor Médio do Pedido],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total Comprado]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Valor Médio do Pedido] ASC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   28 - Pedidos com maior valor total
   Interpretação: os 10 pedidos individuais de maior TotalDue, com cliente
   e data do pedido.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    soh.SalesOrderID AS [Código do Pedido],
    soh.SalesOrderNumber AS [Número do Pedido],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    CAST(soh.OrderDate AS date) AS [Data do Pedido],
    ROUND(soh.SubTotal, 2) AS [Subtotal],
    ROUND(soh.TaxAmt, 2) AS [Impostos],
    ROUND(soh.Freight, 2) AS [Frete],
    ROUND(soh.TotalDue, 2) AS [Valor Total do Pedido]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
ORDER BY [Valor Total do Pedido] DESC, [Código do Pedido] ASC;


/* ----------------------------------------------------------------------------
   29 - Pedidos com menor valor total
   Interpretação: os 10 pedidos individuais de menor TotalDue, com cliente
   e data do pedido.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    soh.SalesOrderID AS [Código do Pedido],
    soh.SalesOrderNumber AS [Número do Pedido],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    CAST(soh.OrderDate AS date) AS [Data do Pedido],
    ROUND(soh.SubTotal, 2) AS [Subtotal],
    ROUND(soh.TaxAmt, 2) AS [Impostos],
    ROUND(soh.Freight, 2) AS [Frete],
    ROUND(soh.TotalDue, 2) AS [Valor Total do Pedido]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
ORDER BY [Valor Total do Pedido] ASC, [Código do Pedido] ASC;


/* ----------------------------------------------------------------------------
   30 - Maior margem de lucro percentual
   Interpretação: os 10 produtos com maior margem percentual sobre o preço
   de tabela: (ListPrice - StandardCost) / ListPrice * 100. NULLIF evita
   divisão por zero se algum ListPrice for zero.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    ROUND(p.StandardCost, 2) AS [Custo Padrão],
    ROUND(p.ListPrice, 2) AS [Preço de Tabela],
    ROUND((p.ListPrice - p.StandardCost) / NULLIF(p.ListPrice, 0) * 100, 2) AS [Margem Percentual (%)]
FROM saleslt.Product AS p
WHERE p.ListPrice > 0
ORDER BY [Margem Percentual (%)] DESC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   31 - Menor margem de lucro percentual
   Interpretação: os 10 produtos com menor margem percentual sobre o preço
   de tabela (pode incluir margem negativa, se StandardCost > ListPrice).
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    p.ProductID AS [Código do Produto],
    p.Name AS [Produto],
    ROUND(p.StandardCost, 2) AS [Custo Padrão],
    ROUND(p.ListPrice, 2) AS [Preço de Tabela],
    ROUND((p.ListPrice - p.StandardCost) / NULLIF(p.ListPrice, 0) * 100, 2) AS [Margem Percentual (%)]
FROM saleslt.Product AS p
WHERE p.ListPrice > 0
ORDER BY [Margem Percentual (%)] ASC, [Produto] ASC;


/* ----------------------------------------------------------------------------
   32 - Clientes com maior número de produtos comprados (soma de OrderQty)
   Interpretação: os 10 clientes que compraram mais unidades no total,
   somando OrderQty de todos os itens de todos os pedidos deles.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    SUM(sod.OrderQty) AS [Produtos Comprados (unidades)],
    COUNT(DISTINCT soh.SalesOrderID) AS [Quantidade de Pedidos]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Produtos Comprados (unidades)] DESC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   33 - Clientes com menor número de produtos comprados (soma de OrderQty)
   Interpretação: os 10 clientes que compraram menos unidades no total,
   entre os que compraram ao menos uma vez.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    c.CustomerID AS [Código do Cliente],
    COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS [Cliente ou Empresa],
    SUM(sod.OrderQty) AS [Produtos Comprados (unidades)],
    COUNT(DISTINCT soh.SalesOrderID) AS [Quantidade de Pedidos]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN saleslt.Customer AS c
    ON c.CustomerID = soh.CustomerID
GROUP BY c.CustomerID, c.CompanyName, c.FirstName, c.LastName
ORDER BY [Produtos Comprados (unidades)] ASC, [Cliente ou Empresa] ASC;


/* ----------------------------------------------------------------------------
   34 - Maior valor de venda por categoria
   Interpretação: dentro de cada categoria, o produto com maior valor total
   de venda (soma de LineTotal), via ROW_NUMBER() particionado por
   categoria. O total da categoria inteira é a consulta 44.
   ---------------------------------------------------------------------------- */
WITH VendasPorProduto AS
(
    SELECT
        pc.Name AS Categoria,
        p.ProductID,
        p.Name AS Produto,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeVendida,
        ROW_NUMBER() OVER
        (
            PARTITION BY pc.ProductCategoryID
            ORDER BY SUM(sod.LineTotal) DESC, p.Name ASC
        ) AS Posicao
    FROM saleslt.SalesOrderDetail AS sod
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    GROUP BY pc.ProductCategoryID, pc.Name, p.ProductID, p.Name
)
SELECT
    Categoria AS [Categoria],
    ProductID AS [Código do Produto],
    Produto AS [Produto de Maior Valor na Categoria],
    ROUND(ValorTotal, 2) AS [Valor Total de Venda],
    QuantidadeVendida AS [Quantidade Vendida]
FROM VendasPorProduto
WHERE Posicao = 1
ORDER BY [Valor Total de Venda] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   35 - Menor valor de venda por categoria
   Interpretação: dentro de cada categoria, o produto vendido com menor
   valor total de venda (soma de LineTotal), via ROW_NUMBER() particionado
   por categoria. Produtos sem nenhuma venda ficam fora.
   ---------------------------------------------------------------------------- */
WITH VendasPorProduto AS
(
    SELECT
        pc.Name AS Categoria,
        p.ProductID,
        p.Name AS Produto,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeVendida,
        ROW_NUMBER() OVER
        (
            PARTITION BY pc.ProductCategoryID
            ORDER BY SUM(sod.LineTotal) ASC, p.Name ASC
        ) AS Posicao
    FROM saleslt.SalesOrderDetail AS sod
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    GROUP BY pc.ProductCategoryID, pc.Name, p.ProductID, p.Name
)
SELECT
    Categoria AS [Categoria],
    ProductID AS [Código do Produto],
    Produto AS [Produto de Menor Valor na Categoria],
    ROUND(ValorTotal, 2) AS [Valor Total de Venda],
    QuantidadeVendida AS [Quantidade Vendida]
FROM VendasPorProduto
WHERE Posicao = 1
ORDER BY [Valor Total de Venda] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   36 - Clientes com maior valor total de compras por ano
   Interpretação: em cada ano (OrderDate), o cliente que mais comprou,
   somando TotalDue. ROW_NUMBER() particionado por ano sobre o total já
   agrupado por cliente/ano.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteAno AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(*) AS QuantidadePedidos,
        SUM(soh.TotalDue) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY YEAR(soh.OrderDate), c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Ano,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano
            ORDER BY ValorTotal DESC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteAno
)
SELECT
    Ano AS [Ano],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Mais Comprou no Ano],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC;


/* ----------------------------------------------------------------------------
   37 - Clientes com menor valor total de compras por ano
   Interpretação: em cada ano, o cliente que menos comprou entre os que
   compraram naquele ano (soma de TotalDue). ROW_NUMBER() particionado
   por ano.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteAno AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(*) AS QuantidadePedidos,
        SUM(soh.TotalDue) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY YEAR(soh.OrderDate), c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Ano,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano
            ORDER BY ValorTotal ASC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteAno
)
SELECT
    Ano AS [Ano],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Menos Comprou no Ano],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC;


/* ----------------------------------------------------------------------------
   38 - Maior quantidade vendida por mês
   Interpretação: em cada mês/ano (OrderDate), o produto com maior
   quantidade vendida (soma de OrderQty). ROW_NUMBER() particionado por
   ano/mês sobre o total já agrupado por produto/mês.
   ---------------------------------------------------------------------------- */
WITH VendasPorProdutoMes AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        p.ProductID,
        p.Name AS Produto,
        SUM(sod.OrderQty) AS QuantidadeVendida,
        SUM(sod.LineTotal) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), p.ProductID, p.Name
),
Ranqueado AS
(
    SELECT
        Ano,
        Mes,
        ProductID,
        Produto,
        QuantidadeVendida,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano, Mes
            ORDER BY QuantidadeVendida DESC, Produto ASC
        ) AS Posicao
    FROM VendasPorProdutoMes
)
SELECT
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    ProductID AS [Código do Produto],
    Produto AS [Produto Mais Vendido no Mês],
    QuantidadeVendida AS [Quantidade Vendida],
    ROUND(ValorTotal, 2) AS [Valor Total de Venda]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   39 - Menor quantidade vendida por mês
   Interpretação: em cada mês/ano, o produto vendido com menor quantidade
   (soma de OrderQty). Empates são comuns (muitos produtos com 1 unidade);
   o desempate por nome torna o resultado estável, mas leia como "um dos
   produtos de menor quantidade naquele mês".
   ---------------------------------------------------------------------------- */
WITH VendasPorProdutoMes AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        p.ProductID,
        p.Name AS Produto,
        SUM(sod.OrderQty) AS QuantidadeVendida,
        SUM(sod.LineTotal) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), p.ProductID, p.Name
),
Ranqueado AS
(
    SELECT
        Ano,
        Mes,
        ProductID,
        Produto,
        QuantidadeVendida,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano, Mes
            ORDER BY QuantidadeVendida ASC, Produto ASC
        ) AS Posicao
    FROM VendasPorProdutoMes
)
SELECT
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    ProductID AS [Código do Produto],
    Produto AS [Produto Menos Vendido no Mês],
    QuantidadeVendida AS [Quantidade Vendida],
    ROUND(ValorTotal, 2) AS [Valor Total de Venda]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   40 - Clientes com maior número de pedidos por mês
   Interpretação: em cada mês/ano (OrderDate), o cliente com mais pedidos.
   ROW_NUMBER() particionado por ano/mês.
   ---------------------------------------------------------------------------- */
WITH PedidosPorClienteMes AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(*) AS QuantidadePedidos,
        SUM(soh.TotalDue) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Ano,
        Mes,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano, Mes
            ORDER BY QuantidadePedidos DESC, ValorTotal DESC, Cliente ASC
        ) AS Posicao
    FROM PedidosPorClienteMes
)
SELECT
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente com Mais Pedidos no Mês],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   41 - Clientes com menor número de pedidos por mês
   Interpretação: em cada mês/ano, o cliente com menos pedidos entre os que
   pediram naquele mês (normalmente 1 pedido, com muitos empates; desempate
   pelo menor valor e depois pelo nome, só para estabilizar o resultado).
   ---------------------------------------------------------------------------- */
WITH PedidosPorClienteMes AS
(
    SELECT
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(*) AS QuantidadePedidos,
        SUM(soh.TotalDue) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate), c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Ano,
        Mes,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY Ano, Mes
            ORDER BY QuantidadePedidos ASC, ValorTotal ASC, Cliente ASC
        ) AS Posicao
    FROM PedidosPorClienteMes
)
SELECT
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente com Menos Pedidos no Mês],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   42 - Maior valor de venda por mês
   Interpretação: ranking geral dos meses (OrderDate) pelo valor total de
   venda (soma de TotalDue), do maior para o menor. GROUP BY simples,
   porque aqui o mês é a unidade ranqueada.
   ---------------------------------------------------------------------------- */
SELECT
    YEAR(soh.OrderDate) AS [Ano],
    MONTH(soh.OrderDate) AS [Mês],
    DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) AS [Mês de Referência],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total de Venda]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY [Valor Total de Venda] DESC, [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   43 - Menor valor de venda por mês
   Interpretação: ranking geral dos meses (OrderDate) pelo valor total de
   venda (soma de TotalDue), do menor para o maior. Meses sem nenhum pedido
   não aparecem, pois não há linha na base para eles.
   ---------------------------------------------------------------------------- */
SELECT
    YEAR(soh.OrderDate) AS [Ano],
    MONTH(soh.OrderDate) AS [Mês],
    DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) AS [Mês de Referência],
    COUNT(*) AS [Quantidade de Pedidos],
    ROUND(SUM(soh.TotalDue), 2) AS [Valor Total de Venda]
FROM saleslt.SalesOrderHeader AS soh
GROUP BY YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY [Valor Total de Venda] ASC, [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   44 - Categorias com maior valor de venda
   Interpretação: ranking das categorias pelo valor total vendido (soma de
   LineTotal dos itens da categoria), da maior para a menor.
   ---------------------------------------------------------------------------- */
SELECT
    pc.ProductCategoryID AS [Código da Categoria],
    pc.Name AS [Categoria],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda],
    SUM(sod.OrderQty) AS [Quantidade Vendida],
    COUNT(DISTINCT sod.SalesOrderID) AS [Pedidos com a Categoria]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.ProductCategoryID, pc.Name
ORDER BY [Valor Total de Venda] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   45 - Categorias com menor valor de venda
   Interpretação: ranking das categorias pelo valor total vendido (soma de
   LineTotal), da menor para a maior. Categorias sem nenhuma venda ficam
   fora (não há itens para somar).
   ---------------------------------------------------------------------------- */
SELECT
    pc.ProductCategoryID AS [Código da Categoria],
    pc.Name AS [Categoria],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda],
    SUM(sod.OrderQty) AS [Quantidade Vendida],
    COUNT(DISTINCT sod.SalesOrderID) AS [Pedidos com a Categoria]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.ProductCategoryID, pc.Name
ORDER BY [Valor Total de Venda] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   46 - Clientes com maior valor total por categoria
   Interpretação: dentro de cada categoria, o cliente que mais comprou
   produtos dela (soma de LineTotal dos itens da categoria; TotalDue não é
   usado aqui para não duplicar o valor do pedido entre categorias).
   ROW_NUMBER() particionado por categoria.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteCategoria AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeComprada
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY pc.ProductCategoryID, pc.Name, c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        CustomerID,
        Cliente,
        ValorTotal,
        QuantidadeComprada,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID
            ORDER BY ValorTotal DESC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteCategoria
)
SELECT
    Categoria AS [Categoria],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Mais Comprou na Categoria],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado],
    QuantidadeComprada AS [Quantidade Comprada]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Valor Total Comprado] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   47 - Clientes com menor valor total por categoria
   Interpretação: dentro de cada categoria, o cliente que menos comprou
   produtos dela, entre os que compraram ao menos um item da categoria
   (soma de LineTotal). ROW_NUMBER() particionado por categoria.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteCategoria AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeComprada
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY pc.ProductCategoryID, pc.Name, c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        CustomerID,
        Cliente,
        ValorTotal,
        QuantidadeComprada,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID
            ORDER BY ValorTotal ASC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteCategoria
)
SELECT
    Categoria AS [Categoria],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Menos Comprou na Categoria],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado],
    QuantidadeComprada AS [Quantidade Comprada]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Valor Total Comprado] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   48 - Maior quantidade vendida por categoria
   Interpretação: ranking das categorias pela quantidade total vendida
   (soma de OrderQty), da maior para a menor. GROUP BY simples, porque a
   categoria é a unidade ranqueada.
   ---------------------------------------------------------------------------- */
SELECT
    pc.ProductCategoryID AS [Código da Categoria],
    pc.Name AS [Categoria],
    SUM(sod.OrderQty) AS [Quantidade Total Vendida],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.ProductCategoryID, pc.Name
ORDER BY [Quantidade Total Vendida] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   49 - Menor quantidade vendida por categoria
   Interpretação: ranking das categorias pela quantidade total vendida
   (soma de OrderQty), da menor para a maior. Categorias sem venda ficam
   fora.
   ---------------------------------------------------------------------------- */
SELECT
    pc.ProductCategoryID AS [Código da Categoria],
    pc.Name AS [Categoria],
    SUM(sod.OrderQty) AS [Quantidade Total Vendida],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda]
FROM saleslt.SalesOrderDetail AS sod
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.ProductCategoryID, pc.Name
ORDER BY [Quantidade Total Vendida] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   50 - Clientes com maior número de pedidos por categoria
   Interpretação: dentro de cada categoria, o cliente com mais pedidos que
   contêm ao menos um item da categoria (contagem de SalesOrderID
   distintos; um pedido com itens de duas categorias conta nas duas).
   ROW_NUMBER() particionado por categoria.
   ---------------------------------------------------------------------------- */
WITH PedidosPorClienteCategoria AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(DISTINCT soh.SalesOrderID) AS QuantidadePedidos,
        SUM(sod.LineTotal) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY pc.ProductCategoryID, pc.Name, c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID
            ORDER BY QuantidadePedidos DESC, ValorTotal DESC, Cliente ASC
        ) AS Posicao
    FROM PedidosPorClienteCategoria
)
SELECT
    Categoria AS [Categoria],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente com Mais Pedidos na Categoria],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total na Categoria]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Quantidade de Pedidos] DESC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   51 - Clientes com menor número de pedidos por categoria
   Interpretação: dentro de cada categoria, o cliente com menos pedidos
   contendo itens dela, entre os que compraram da categoria (normalmente 1
   pedido, com empates; desempate pelo menor valor e pelo nome).
   ROW_NUMBER() particionado por categoria.
   ---------------------------------------------------------------------------- */
WITH PedidosPorClienteCategoria AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        COUNT(DISTINCT soh.SalesOrderID) AS QuantidadePedidos,
        SUM(sod.LineTotal) AS ValorTotal
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY pc.ProductCategoryID, pc.Name, c.CustomerID, c.CompanyName, c.FirstName, c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        CustomerID,
        Cliente,
        QuantidadePedidos,
        ValorTotal,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID
            ORDER BY QuantidadePedidos ASC, ValorTotal ASC, Cliente ASC
        ) AS Posicao
    FROM PedidosPorClienteCategoria
)
SELECT
    Categoria AS [Categoria],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente com Menos Pedidos na Categoria],
    QuantidadePedidos AS [Quantidade de Pedidos],
    ROUND(ValorTotal, 2) AS [Valor Total na Categoria]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Quantidade de Pedidos] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   52 - Maior valor de venda por categoria e mês
   Interpretação: ranking geral das combinações categoria + mês/ano
   (OrderDate) pelo valor vendido (soma de LineTotal), mostrando as 10
   combinações de maior valor. GROUP BY simples, porque a combinação
   categoria/mês é a unidade ranqueada.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    pc.Name AS [Categoria],
    YEAR(soh.OrderDate) AS [Ano],
    MONTH(soh.OrderDate) AS [Mês],
    DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) AS [Mês de Referência],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda],
    SUM(sod.OrderQty) AS [Quantidade Vendida]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.Name, YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY [Valor Total de Venda] DESC, [Categoria] ASC, [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   53 - Menor valor de venda por categoria e mês
   Interpretação: as 10 combinações categoria + mês/ano (OrderDate) de
   menor valor vendido (soma de LineTotal), entre as combinações que
   tiveram ao menos uma venda.
   ---------------------------------------------------------------------------- */
SELECT TOP (10)
    pc.Name AS [Categoria],
    YEAR(soh.OrderDate) AS [Ano],
    MONTH(soh.OrderDate) AS [Mês],
    DATEFROMPARTS(YEAR(soh.OrderDate), MONTH(soh.OrderDate), 1) AS [Mês de Referência],
    ROUND(SUM(sod.LineTotal), 2) AS [Valor Total de Venda],
    SUM(sod.OrderQty) AS [Quantidade Vendida]
FROM saleslt.SalesOrderHeader AS soh
INNER JOIN saleslt.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
INNER JOIN saleslt.Product AS p
    ON p.ProductID = sod.ProductID
INNER JOIN saleslt.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
GROUP BY pc.Name, YEAR(soh.OrderDate), MONTH(soh.OrderDate)
ORDER BY [Valor Total de Venda] ASC, [Categoria] ASC, [Ano] ASC, [Mês] ASC;


/* ----------------------------------------------------------------------------
   54 - Clientes com maior valor total por categoria e mês
   Interpretação: dentro de cada combinação categoria + mês/ano (OrderDate),
   o cliente que mais comprou produtos daquela categoria naquele mês (soma
   de LineTotal). ROW_NUMBER() particionado por categoria, ano e mês.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteCategoriaMes AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeComprada
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY
        pc.ProductCategoryID,
        pc.Name,
        YEAR(soh.OrderDate),
        MONTH(soh.OrderDate),
        c.CustomerID,
        c.CompanyName,
        c.FirstName,
        c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        Ano,
        Mes,
        CustomerID,
        Cliente,
        ValorTotal,
        QuantidadeComprada,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID, Ano, Mes
            ORDER BY ValorTotal DESC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteCategoriaMes
)
SELECT
    Categoria AS [Categoria],
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Mais Comprou na Categoria no Mês],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado],
    QuantidadeComprada AS [Quantidade Comprada]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC, [Categoria] ASC;


/* ----------------------------------------------------------------------------
   55 - Clientes com menor valor total por categoria e mês
   Interpretação: dentro de cada combinação categoria + mês/ano (OrderDate),
   o cliente que menos comprou produtos daquela categoria naquele mês,
   entre os que compraram ao menos um item (soma de LineTotal).
   ROW_NUMBER() particionado por categoria, ano e mês.
   ---------------------------------------------------------------------------- */
WITH ComprasPorClienteCategoriaMes AS
(
    SELECT
        pc.ProductCategoryID,
        pc.Name AS Categoria,
        YEAR(soh.OrderDate) AS Ano,
        MONTH(soh.OrderDate) AS Mes,
        c.CustomerID,
        COALESCE(NULLIF(c.CompanyName, N''), c.FirstName + N' ' + c.LastName) AS Cliente,
        SUM(sod.LineTotal) AS ValorTotal,
        SUM(sod.OrderQty) AS QuantidadeComprada
    FROM saleslt.SalesOrderHeader AS soh
    INNER JOIN saleslt.SalesOrderDetail AS sod
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN saleslt.Product AS p
        ON p.ProductID = sod.ProductID
    INNER JOIN saleslt.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    INNER JOIN saleslt.Customer AS c
        ON c.CustomerID = soh.CustomerID
    GROUP BY
        pc.ProductCategoryID,
        pc.Name,
        YEAR(soh.OrderDate),
        MONTH(soh.OrderDate),
        c.CustomerID,
        c.CompanyName,
        c.FirstName,
        c.LastName
),
Ranqueado AS
(
    SELECT
        Categoria,
        Ano,
        Mes,
        CustomerID,
        Cliente,
        ValorTotal,
        QuantidadeComprada,
        ROW_NUMBER() OVER
        (
            PARTITION BY ProductCategoryID, Ano, Mes
            ORDER BY ValorTotal ASC, Cliente ASC
        ) AS Posicao
    FROM ComprasPorClienteCategoriaMes
)
SELECT
    Categoria AS [Categoria],
    Ano AS [Ano],
    Mes AS [Mês],
    DATEFROMPARTS(Ano, Mes, 1) AS [Mês de Referência],
    CustomerID AS [Código do Cliente],
    Cliente AS [Cliente que Menos Comprou na Categoria no Mês],
    ROUND(ValorTotal, 2) AS [Valor Total Comprado],
    QuantidadeComprada AS [Quantidade Comprada]
FROM Ranqueado
WHERE Posicao = 1
ORDER BY [Ano] ASC, [Mês] ASC, [Categoria] ASC;


/* ============================================================================
   Fim do arquivo: 55 consultas numeradas (01 a 55).
   Lembrete: as consultas 22 e 23 não medem estoque na AdventureWorksLT
   (a base não tem tabela de inventário); são proxies de giro rotulados,
   com a versão de estoque da AdventureWorks completa comentada.
   ============================================================================ */
