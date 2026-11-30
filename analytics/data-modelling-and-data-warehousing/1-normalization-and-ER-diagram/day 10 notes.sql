select * 
from orders

-- data redundancy
-- data consistency 
-- new product , new customer 
null null product id , product name , null null
--data modelling 
--inserts faster
--

select * from orders where customer_id=1

select * from products

insert 

entity -> customer , city , product , orders


1, apple , 100
1, orange , 101
2 , 

with cte as (
select  city,state,region,country
, ROW_NUMBER() over(partition by city order by order_date desc) as rn
from orders
)
select  ROW_NUMBER() over(order by city ) as id ,city,state,region,country
into cities1
from cte where rn=1


select * from cities1;

with cte as (
select postal_code,cities1.id as city_id
, ROW_NUMBER() over(partition by postal_code order by postal_code) as rn
from orders 
inner join cities1 on orders.city=cities1.city
where postal_code is not null
)
select ROW_NUMBER() over(order by postal_code) as id,postal_code,city_id  into pincode
from cte
where rn=1

select * from pincode

ankit
ankit bansal

1 ankit bansal 
city 
1, Raipur , state
2, Raipur , state









