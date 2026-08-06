/*--------------------------------------------------------------------------------------------------
- A detailed report on how each products is currently performing within the business operations
--------------------------------------------------------------------------------------------------*/

create view gold.report_products as
with base_query as (
/*---------------------------------------------------------------------------------
1) Base Query: Retrieves core columns from fact_sales and dim_products
---------------------------------------------------------------------------------*/
select 
	f.order_number,
	f.order_date,
	f.customer_key,
	f.sales,
	f.quantity,
	p.product_key,
	p.product_name, 
	p.category,
	p.subcategory,
	p.product_cost

from gold.fact_sales f
left join gold.dim_products p
on f.product_key = p.product_key
where f.order_date is not null
),
product_aggregations as(
/*-------------------------------------------------------------
2) Product aggregations: summarizes key metrics at the product level
-------------------------------------------------------------*/
select
	product_key,
	product_name, 
	category,
	subcategory,
	product_cost,
	count(distinct order_number) as total_orders,
	sum(sales) as total_sales,
	sum(quantity) as total_quantity_sold,
	count(distinct customer_key) as total_customers,
	max(order_date) as last_order_date,
	min(order_date) as first_order_date,
	datediff(month, min(order_date), max(order_date)) as lifespan,
	round(avg(cast(sales as float) / nullif(quantity,0)),1) as avg_selling_price
from base_query
group by product_key, product_name, category, subcategory, product_cost
)
/*----------------------------------------------------------------------
3) Final Query: Combines all product results into one output
----------------------------------------------------------------------*/
select	
	product_key,
	product_name, 
	category,
	subcategory,
	product_cost, 
	last_order_date,
	datediff(month, last_order_date, getdate()) as recency_in_months, 
	case
		when total_sales > 50000 then 'High Performer'
		when total_sales >= 10000 then 'Mid range'
		else 'Low-Performer'
	end as product_segmentations,
	lifespan,
	total_orders,
	total_sales,
	total_quantity_sold,
	total_customers,
	avg_selling_price,
	--Average order revenue(AVO)
	case when total_orders = 0 then 0
		else cast(total_sales as float)/nullif(total_orders,0)
	end avg_order_revenue,

	--Average monthly revenue
	case when lifespan = 0 then total_sales
		else CAST(total_sales AS FLOAT) / NULLIF(lifespan,0)
	end as avg_monthly_revenue
from product_aggregations

select * from gold.report_products
