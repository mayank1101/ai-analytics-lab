--products
select Product_ID, Product_Name, round(avg(sales/quantity),2) as price from orders group by product_id,product_name
select distinct Customer_ID,Customer_Name from orders

--category table 
drop table tbl_category
select ROW_NUMBER() over(order by category) as id,category into tbl_category from 
(select distinct category from orders) a
--select * from tbl_category
select ROW_NUMBER() over(order by sub_category) as id , * into tbl_sub_category from 
(select distinct  sub_category, c.id as category_id from orders o
inner join tbl_category c on o.category=c.category
) A
--select * from tbl_sub_category
select ROW_NUMBER() over(order by product_code) as id ,*  into tbl_products from 
(select product_id as product_code,product_name,sc.id as sub_category_id,round(avg(sales/quantity),2) as unit_cost
from orders o
inner join tbl_sub_category sc on o.sub_category=sc.sub_category
group by product_id,product_name,sc.id
) A

--select * from tbl_products
select postal_code from orders group by postal_code having COUNT(distinct city)>1
order by city,postal_code
select * from orders where postal_code=92024


select 1 as id ,(select distinct country from orders) as country into tbl_country
--select * from tbl_country

select ROW_NUMBER() over(order by region) as id,* into tbl_regions from
(select distinct region , 1 as country_id from orders) a

--select * from tbl_regions

select ROW_NUMBER() over(order by state) as id,* into tbl_states  from
(select distinct state,r.id as region_id 
from orders o
inner join tbl_regions r on o.region=r.region
) A

--select * from tbl_states

select ROW_NUMBER() over(order by city) as id,* into tbl_cities  from
(
select  city,max(s.id) as state_id
from orders o
inner join tbl_states s on o.state=s.state
group by city
) A

--select * from tbl_cities

select ROW_NUMBER() over(order by postal_code) as id,* into tbl_postal_codes  from
(select postal_code,max(c.id) as city_id
from orders o
inner join tbl_cities c on o.city=c.city
group by postal_code
) A

--select * from tbl_postal_codes
drop table tbl_customers
select ROW_NUMBER() over(order by customer_id) as id,customer_name,gender,email_address into tbl_customers
from
(select distinct customer_id, customer_name , case when cast(RIGHT(customer_id,5) as int)%2=0 then 'M' else 'F' end as gender
, lower(concat(LEFT(customer_name,3), RIGHT(customer_name,2), '@namastesql.com')) as email_address
from orders ) A


--select * from tbl_customers

select order_id,order_date,customer_id,postal_code from orders
