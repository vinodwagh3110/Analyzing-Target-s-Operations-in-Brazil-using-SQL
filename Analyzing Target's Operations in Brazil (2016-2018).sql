create database if not exists olist_ecommerce;

use olist_ecommerce;

-- Load the Dataset in it.

/* 
customers.csv: Information about the customers.
sellers.csv: Information about the sellers.
order_items.csv: Details of the order items.
geolocation.csv: Geographical information.
payments.csv: Payment details.
order_reviews.csv:  reviews.
orders.csv: Order details.
products.csv: Product details.
*/

-- Initial Exploration :- Check the structure & characteristics of the dataset.
select 
	(select count(*)  from customers) as customers_row_count,
	(select count(*)  from sellers) as sellers_row_count,
	(select count(*)  from orders) as orders_row_count,
	(select count(*)  from order_items) as order_items_row_count,
	(select count(*)  from geolocation) as geolocation_row_count,
	(select count(*)  from payments) as payments_row_count,
	(select count(*)  from order_reviews) as order_reviews_row_count,
	(select count(*)  from products) as products_row_count;


-- Identify Missing Values
SELECT
    COUNT(*) AS Total_Rows,
    SUM(customer_id IS NULL) AS customer_id_Null,
    SUM(customer_unique_id IS NULL) AS customer_unique_id_Null,
    SUM(customer_zip_code_prefix IS NULL) AS zip_code_Null,
    SUM(customer_city IS NULL) AS city_Null,
    SUM(customer_state IS NULL) AS state_Null
FROM customers;

-- Data type of all columns in the "customers" table.
describe customers;

-- Get the time range between which the orders were placed.

select min(str_to_date(order_purchase_timestamp,'%Y-%m-%d')) as Purchases_starting_date,
		max(str_to_date(order_purchase_timestamp,'%Y-%m-%d')) as Purchases_ending_date,
        datediff( max(str_to_date(order_purchase_timestamp,'%Y-%m-%d')) ,min(str_to_date(order_purchase_timestamp,'%Y-%m-%d')) ) as No_of_days_data
        from orders ;
        
-- Count the cities & states of customers who ordered during the given period.
select count( distinct customer_city) as no_of_cities,
	count(distinct customer_state) as no_of_states
	from customers c join 
		orders o on c.customer_id = o.customer_id;
        
-- Identify trends in the number of orders placed over the years.
select count(order_delivered_carrier_date) as Total_order_place_all_years from orders;

select 	year(order_delivered_carrier_date) as years ,
		count(order_delivered_carrier_date)
	from orders 
	group by year(order_delivered_carrier_date)
	order by years desc ;
    
-- Detect any monthly seasonality in the number of orders.
select monthname(order_purchase_timestamp) as Month_Name,
	   count(*) as order_count
	from orders
    group by monthname(order_purchase_timestamp) , month(order_purchase_timestamp)
    order by month(order_purchase_timestamp) ;
    
-- Determine the time of day when Brazilian customers mostly place orders (Dawn, Morning, Afternoon, or Night).
select 
	  sum(case when time(order_purchase_timestamp) > '05:30:00' and time(order_purchase_timestamp) < '06:30:00' then 1 else 0 end) as Dawn_order_count,
	  sum(case when time(order_purchase_timestamp) > '06:30:00' and time(order_purchase_timestamp) < '12:00:00' then 1 else 0 end) as Morning_order_count,
	  sum(case when time(order_purchase_timestamp) > '12:00:00' and time(order_purchase_timestamp) < '18:30:00' then 1 else 0 end) as Afternoon_order_count,
	  sum(case when time(order_purchase_timestamp) > '18:30:00' and time(order_purchase_timestamp) < '05:30:00' then 1 else 0 end) as Night_order_count
from orders;
    
-- Month-on-month number of orders placed in each state.
select customer_state, monthname(order_purchase_timestamp) as Month_Name, count(*) as order_place
	from orders o 
    join customers c on o.customer_id = c.customer_id
    group by customer_state, monthname(order_purchase_timestamp), month(order_purchase_timestamp)
    order by  month(order_purchase_timestamp) , order_place desc;
    
-- Distribution of customers across all states.
select customer_state,
		count(*) as Customer_count
	from customers
    group by customer_state
    order by Customer_count desc;
    
-- Analyze money movement by looking at order prices, freight, and other factors.

	-- a) Calculate total product sales , total freight amount , Freight_percentage
		select sum(price) as Total_sales, sum(freight_value) as Total_freight_amount,
				sum(freight_value) * 100 / nullif(sum(price),0) as Freight_percentage
			from order_items;
            
	-- b) Calculate avg order_amount and freight avg amount .
		select round(avg(price),2) as avg_order_amount,
				round(avg(freight_value),2) as avg_freight_amt
			from order_items;
            
	-- c) Analyze payment movement
		select payment_type, sum(payment_value) as payment_amt 
			from payments
            group by payment_type
            order by payment_amt desc;
            
	-- d) Calculate total order value (Product price + Freight)
		select round(sum(price + freight_value),2) as customer_spend_amt 
			from order_items;
            
   -- e) Analyze monthly revenue trends delivered Products
	select year(order_purchase_timestamp) as year ,monthname(order_purchase_timestamp) as Month_Name,
			sum(price) as Revenue
		from orders a 
        join order_items b on a.order_id = b.order_id
        where order_status = "Delivered"
        group by  year(order_purchase_timestamp),monthname(order_purchase_timestamp), month(order_purchase_timestamp)
        order by  year,Revenue desc;
            
	-- f) Analyze order prices by category
		select product_category, 
				sum(price) as Total_order_price, 
                avg(freight_value) as avg_freight_value,
                avg(price) as avg_order_price
			from products a 
            join order_items b 
            on a.product_id = b.product_id
            group by product_category
            order by Total_order_price desc, avg_order_price desc , avg_freight_value desc;
            
-- 11. Calculate the percentage increase in the cost of orders from 2017 to 2018 (Jan-Aug).
with cte as (
			select sum(case when year(order_purchase_timestamp) = '2017' then (price + freight_value) else 0 end ) as '2017_total_revenue',
					sum(case when year(order_purchase_timestamp) = '2018' then (price + freight_value) else 0 end ) as '2018_total_revenue'
				from order_items a 
					join orders b
					on a.order_id = b.order_id
				where month(order_purchase_timestamp) between 1 and 8 )
                
select 2017_total_revenue, 2018_total_revenue ,
		(2018_total_revenue - 2017_total_revenue) * 100 / nullif(2017_total_revenue,0) as Percentage_reveneu_increment
	from cte;
    
-- Calculate the total & average value of order prices and freight for each state.
select  customer_state,
		sum(order_purchase_timestamp)  as Total_price,
		avg(order_purchase_timestamp) as avg_price,
        avg(freight_value) as avg_freight_value
		from order_items a 
			join orders b on a.order_id = b.order_id
            join customers c on b.customer_id = c.customer_id
		group by customer_state
        order by Total_price desc , avg_price desc, avg_freight_value desc;
        
-- Analysis on Sales, Freight, and Delivery Time (20 points)

-- Calculate the delivery time and the difference between estimated and actual delivery dates.
with cte as(
        select timestampdiff(day, order_purchase_timestamp, order_delivered_customer_date) as Actual_delivery_day,
			   timestampdiff(day, order_purchase_timestamp, order_estimated_delivery_date) as estimate_delivery_day
			from orders
            where order_purchase_timestamp is not null and order_delivered_customer_date is not null
			and order_estimated_delivery_date is not null )

select Actual_delivery_day, 
		estimate_delivery_day,
        (estimate_delivery_day - Actual_delivery_day) as delivery_diff
        from cte;
        
-- Identify the top 5 states with the highest & lowest average freight values.
		-- Top 5 highest_freight Values
        
select customer_state, avg(freight_value) as avg_freight_value 
		from customers a 
			join orders b on a.customer_id = b.customer_id
            join order_items c on b.order_id = c.order_id
		group by customer_state
        order by avg_freight_value desc
        limit 5;

		-- Top 5 lowest avg_freight_value state
        select customer_state, avg(freight_value) as avg_freight_value 
		from customers a 
			join orders b on a.customer_id = b.customer_id
            join order_items c on b.order_id = c.order_id
		group by customer_state
        order by avg_freight_value 
        limit 5;
        
        
-- Identify the top 5 states with the highest & lowest average delivery times.
	-- a.	Top 5 Highest avg_delivery_time States
 select customer_state, 
		avg(timestampdiff(day, order_purchase_timestamp, order_estimated_delivery_date))  as avg_delivery_time
		from customers a 
			join orders b on a.customer_id = b.customer_id
            join order_items c on b.order_id = c.order_id
		group by customer_state
        order by avg_delivery_time desc
        limit 5;
        
        -- b.	Top 5 Highest avg_delivery_time States
	select customer_state, 
		avg(timestampdiff(day, order_purchase_timestamp, order_delivered_customer_date))  as avg_delivery_time
		from customers a 
			join orders b on a.customer_id = b.customer_id
            join order_items c on b.order_id = c.order_id
		group by customer_state
        order by avg_delivery_time 
        limit 5;
        
-- Identify the top 5 states where delivery is faster than the estimated date.
select
    c.customer_state,
    count(o.order_id) as total_orders,
    round(avg(datediff(o.order_estimated_delivery_date,o.order_delivered_customer_date )), 2) as average_days_early
from orders o
join customers c
    on o.customer_id = c.customer_id
where o.order_delivered_customer_date is not null
  and o.order_estimated_delivery_date is not null
  and o.order_delivered_customer_date < o.order_estimated_delivery_date
group by c.customer_state
order by average_days_early desc
limit 5;
        
-- Analysis Based on Payments
 
-- Month-on-month number of orders placed using different payment types.
select  monthname(order_purchase_timestamp) as MonthNam,
        payment_type, count(distinct a.order_id) as order_place
		from payments a 
			join orders b on a.order_id = b.order_id
            group by month(order_purchase_timestamp),
            monthname(order_purchase_timestamp), payment_type
            order by month(order_purchase_timestamp), order_place desc; 
            
            
-- Number of orders based on payment installments.
select
    payment_installments,
    count(distinct order_id) as total_orders
from payments
group by payment_installments
order by payment_installments;