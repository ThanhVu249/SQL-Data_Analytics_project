*/
------------------------------------------------------------------------------------------
1. A thorough report regarding customers' behavior and how much impact they have on the business
----------------------------------------------------------------------------------------- 
*/

create view gold.report_customers as 
with base_query as (
select 
f.order_number, 
f.product_key,
f.order_date,
f.sales,
f.quantity,
c.customer_key,
c.customer_number,
concat(c.customer_first_name, ' ', c.customer_last_name) as customer_name,
datediff(year, c.birth_date, getdate()) age
from gold.fact_sales f
left join gold.dim_customers c 
on c.customer_key = f.customer_key
),
customer_aggregations as(
select 
	customer_key,
	customer_number,
	customer_name,
	age,
	count(distinct order_number) total_orders,
	sum(sales) as total_sales,
	sum(quantity) as total_quantity,
	count(distinct product_key) as total_products,
	max(order_date) as last_order_date,
	datediff(month, min(order_date), max(order_date)) as lifespan
from base_query 
group by customer_key, customer_number, customer_name, age
)
select
case when lifespan >= 12 and total_sales > 5000 then 'VIP'
	when lifespan >= 12 and total_sales <= 5000 then 'Regular'
	else 'New'
end as customer_segmentaions,
case when age < 20 then 'Young'
	when age between 20 and 50 then 'Adult'
	else 'Elder'
end as customer_age_group,
datediff (month, last_order_date, getdate()) as recency,
case when total_sales = 0 then 0
	else total_sales / total_orders
end as average_order_value, --Average order value (AVO)
--Comupute average montly spend
case when lifespan = 0 then total_sales
	else total_sales / lifespan
end as average_monthly_spend
from customer_aggregations
