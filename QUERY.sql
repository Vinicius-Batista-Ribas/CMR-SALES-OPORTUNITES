-- 1 - VISÃO GERAL

-- Calcula:
-- SUM(p.sales_price) → receita potencial (se tudo fosse vendido pelo preço cheio)
-- SUM(sp.close_value) → receita real (o que de fato entrou)
-- Diferença → perda por desconto, negociação ou oportunidades não convertidas corretamente
SELECT 
    SUM(p.sales_price) AS receita_total,       
    SUM(sp.close_value) AS valor_vendido,      
    SUM(p.sales_price) - SUM(sp.close_value) AS diferenca  
FROM sales_pipeline sp
JOIN products p
    ON sp.product = p.product
WHERE sp.close_value IS NOT NULL;


-- Conta todas as oportunidades existentes no pipeline
-- Serve como base para calcular taxas (conversão, perda, etc.)
SELECT 
  COUNT(opportunity_id) AS qtd_oportunidades 
FROM sales_pipeline;


-- Conta quantas oportunidades foram convertidas em venda
-- Calcula a taxa de conversão geral do funil
-- Fórmula: (vendas / total oportunidades) * 100
SELECT 
  COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) AS qtd_vendido,
  ROUND(
    (COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) * 100.0) 
    / COUNT(opportunity_id),
    2
  ) AS perct_vendidos
FROM sales_pipeline;


-- 2 - FUNIL DE VENDAS

-- Mostra a distribuição do pipeline por etapa
-- Ajuda a entender onde estão concentradas as oportunidades
SELECT 
    deal_stage AS estado_venda,
    COUNT(opportunity_id) AS quantidade
FROM sales_pipeline    
GROUP BY deal_stage;


-- Calcula a porcentagem de cada etapa do funil
-- Permite analisar gargalos (ex: muito em Prospecting e pouco em Won)
SELECT 
    ROUND((COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS won,
    ROUND((COUNT(CASE WHEN deal_stage = 'Lost' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS lost,
    ROUND((COUNT(CASE WHEN deal_stage = 'Engaging' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS engaging,
    ROUND((COUNT(CASE WHEN deal_stage = 'Prospecting' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS prospecting
FROM sales_pipeline;


-- Calcula:
-- Quantidade de oportunidades por etapa
-- Tempo médio entre início do contato e fechamento
-- Usado para medir eficiência do ciclo de vendas
SELECT 
    deal_stage,
    COUNT(opportunity_id) AS quantidade,
    ROUND(
        AVG(julianday(close_date) - julianday(engage_date)), 
        2
    ) AS diferenca_dias
FROM sales_pipeline
WHERE close_date IS NOT NULL
  AND engage_date IS NOT NULL
GROUP BY deal_stage;



-- 3 - PERFORMANCE COMERCIAL

-- Avalia desempenho dos vendedores:
-- Volume (quantidade)
-- Receita gerada
-- Eficiência (taxa de conversão)
SELECT 
    sales_agent,
    COUNT(*) AS total_oportunidades,
    SUM(CASE WHEN deal_stage = 'Won' THEN close_value ELSE 0 END) AS receita,
    ROUND(
        COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) * 100.0 / COUNT(*),
        2
    ) AS taxa_conversao
FROM sales_pipeline
GROUP BY sales_agent
ORDER BY receita DESC;


-- Ranking de vendedores por taxa de conversão
-- Aqui o foco é eficiência, não volume
SELECT 
    sales_agent,
    ROUND(
        (COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) * 100.0) 
        / COUNT(opportunity_id),
        2
    ) AS won
FROM sales_pipeline
GROUP BY sales_agent
ORDER BY won DESC;


-- Soma a receita por gerente
-- Permite avaliar performance de liderança/equipe
SELECT 
    sales_teams.manager,
    SUM(sales_pipeline.close_value) AS receita
FROM sales_pipeline
JOIN sales_teams
    ON sales_pipeline.sales_agent = sales_teams.sales_agent
GROUP BY manager;



-- 4 - REGIÃO

-- Analisa performance por localização
-- Identifica regiões mais lucrativas e eficientes
SELECT 
    accounts.office_location,
    COUNT(*) AS total_oportunidades,
    SUM(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN sales_pipeline.close_value ELSE 0 END) AS receita,
    ROUND(
        COUNT(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN 1 END) * 100.0 / COUNT(*),
        2
    ) AS taxa_conversao
FROM sales_pipeline
JOIN accounts
    ON sales_pipeline.account = accounts.account
GROUP BY accounts.office_location
ORDER BY receita DESC;


-- Distribuição do funil por região
-- Ajuda a entender comportamento regional de vendas
SELECT 
    accounts.office_location,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS won,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Lost' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS lost,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Engaging' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS engaging,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Prospecting' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS prospecting
FROM sales_pipeline
JOIN accounts
    ON sales_pipeline.account = accounts.account
GROUP BY accounts.office_location;


-- Volume de oportunidades por região
-- Útil para entender onde há mais demanda
SELECT 
    accounts.office_location,
    COUNT(sales_pipeline.opportunity_id) AS qtd_vendas
FROM sales_pipeline
JOIN accounts
    ON sales_pipeline.account = accounts.account
GROUP BY accounts.office_location
ORDER BY qtd_vendas DESC;



-- 5 - CLIENTES

-- Receita total gerada por cada cliente
-- Identifica clientes mais valiosos
SELECT account,
	sum(close_value) as renda_empresa
from sales_pipeline
where deal_stage = 'Won'
GROUP by account
ORDER BY renda_empresa DESC;


-- Frequência de compra por cliente
-- Identifica clientes recorrentes
SELECT 
	account,
	count(opportunity_id) as qtd_compras
from sales_pipeline
where deal_stage = 'Won'
GROUP by account
ORDER BY qtd_compras DESC;


-- Receita por setor
-- Mostra quais segmentos são mais lucrativos
select 
	accounts.sector,
    SUM(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN sales_pipeline.close_value ELSE 0 END) AS receita
from sales_pipeline
join accounts
	on accounts.account = sales_pipeline.account
group by accounts.sector
order by receita DESC;



-- 6 - PRODUTOS

-- Volume e receita por produto
-- Identifica produtos mais vendidos e mais lucrativos
select 
	product,
    count(product) as qtd_vendida,
   	sum(close_value) as receita
from sales_pipeline
where deal_stage = 'Won'
GROUP by product;


-- Taxa de sucesso por produto
-- Mostra quais produtos são mais fáceis/difíceis de vender
SELECT 
    product,
    ROUND((COUNT(CASE WHEN deal_stage = 'Won' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS won,
    ROUND((COUNT(CASE WHEN deal_stage = 'Lost' THEN 1 END) * 100.0) / COUNT(opportunity_id), 2) AS lost
FROM sales_pipeline
GROUP by product;



-- 7 - ANÁLISE TEMPORAL

-- Evolução mensal de vendas
-- Mostra sazonalidade e crescimento
select 	
	strftime('%m/%Y', close_date) as data,
    COUNT(opportunity_id) AS QTD,
	sum(close_value ) as total
from sales_pipeline
where deal_stage = 'Won'
group by data
order by data;


-- Taxa de conversão ao longo do tempo
-- Permite ver melhora ou piora do funil
select 	
	strftime('%m/%Y', close_date) as data,
	ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS Vendidas
from sales_pipeline
group by data
order by data;



-- 8 - ANÁLISE DE PERDAS

-- Produtos com maior taxa de perda
-- Ajuda a identificar problemas de preço, posicionamento ou concorrência
select 
	product,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Lost' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS perct_perdas
from sales_pipeline
group by product
ORDER by perct_perdas DESC;


-- Setores com maior taxa de churn (abandono)
-- Identifica segmentos menos aderentes ao produto
select 
	accounts.sector,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Lost' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS perct_perdas
from sales_pipeline
join accounts
	on accounts.account = sales_pipeline.account
group by accounts.sector
ORDER by perct_perdas DESC;


-- Perfil de clientes com maior taxa de conversão
-- Permite identificar ICP (cliente ideal)
select 
	accounts.account,
	accounts.revenue,
	accounts.year_established,
    accounts.employees,
    accounts.subsidiary_of,
    ROUND((COUNT(CASE WHEN sales_pipeline.deal_stage = 'Won' THEN 1 END) * 100.0) / COUNT(sales_pipeline.opportunity_id), 2) AS perct_vendas
from sales_pipeline
join accounts
	on accounts.account = sales_pipeline.account
group by accounts.account
ORDER by perct_vendas DESC;