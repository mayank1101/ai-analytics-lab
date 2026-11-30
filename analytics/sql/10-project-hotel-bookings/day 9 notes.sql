select YEAR(booking_date),MONTH(booking_date) , COUNT(*)
from hotel_bookings
group by YEAR(booking_date),MONTH(booking_date) 
order by YEAR(booking_date),MONTH(booking_date) ;

select YEAR(stay_start_date),MONTH(stay_start_date) , COUNT(*)
from hotel_bookings
group by YEAR(stay_start_date),MONTH(stay_start_date) 
order by YEAR(stay_start_date),MONTH(stay_start_date) ;


select booking_channel, COUNT(*) as cnt
from hotel_bookings
group by booking_channel
order by cnt desc

select * from hotel_bookings;
--1-	write a sql to find top 5 customers who did most number booking in the same city where they live
--. Display customer id and percent of those bookings compare to total number of bookings done by them. 
--In case of tie prefer the customers with higher same city booking percent.

select top 5 hb.customer_id , COUNT(*) as no_of_bookings
, COUNT(case when h.city_id = c.city_id then booking_id  end) as same_city_bookings
, COUNT(case when h.city_id = c.city_id then 1 end) as same_city_bookings1
, SUM(case when h.city_id = c.city_id then 1 end) as same_city_bookings2
, COUNT(case when h.city_id = c.city_id then booking_id  end)*100.0 / COUNT(*) as same_city_bookings_percent
--, h.city_id as hotel_city_id, c.city_id as customer_city_id
from hotel_bookings hb
inner join hotels h on hb.hotel_id=h.id
inner join customers c on hb.customer_id=c.customer_id
--where h.city_id = c.city_id 
group by hb.customer_id
order by same_city_bookings desc, same_city_bookings_percent desc;

--2-write a sql to find percent contribution by females in terms of revenue and no of bookings both for each hotel
with f_cte as (
select hb.hotel_id , COUNT(*) as no_of_bookings , sum(per_night_rate*number_of_nights) as female_revenue
from hotel_bookings hb
inner join customers c on hb.customer_id=c.customer_id
where c.gender='F'
group by hb.hotel_id
)
, t_cte as (
select hotel_id , COUNT(*) as total_bookings , sum(per_night_rate*number_of_nights) as total_revenue
from hotel_bookings
group by hotel_id
)
select t_cte.hotel_id , t_cte.total_bookings , f_cte.no_of_bookings as female_bookings
,female_revenue, total_revenue
,round(f_cte.no_of_bookings*100.0/t_cte.total_bookings,2) as female_booking_percent
,round(f_cte.female_revenue*100/t_cte.total_revenue,2) as female_revenue_percent
from t_cte 
left join f_cte on t_cte.hotel_id=f_cte.hotel_id;


select hb.hotel_id , COUNT(*) as total_bookings 
, sum(case when c.gender='F' then 1 end) as female_bookings
, sum(case when c.gender='F' then per_night_rate*number_of_nights end) as female_revenue
from hotel_bookings hb
inner join customers c on hb.customer_id=c.customer_id
group by hb.hotel_id;

--3-	for each hotel find number of bookings from customers who visit from a different state 
--similar to question 1

--4- 	for each hotel find the date when occupancy was maximum 
--(a customer should not be considered in hotel on the checkout date)

select stay_start_date, COUNT(*) as no_of_bookings
from hotel_bookings
where hotel_id=101
group by stay_start_date
order by no_of_bookings desc

with cte as (
select hotel_id , customer_id 
,stay_start_date as start_date , DATEADD(day,number_of_nights-1,stay_start_date) as end_date
from hotel_bookings
)
, rcte as (
select hotel_id , customer_id, start_date as stay_date,end_date 
from cte
--where hotel_id=107 and customer_id=335 
union all
select hotel_id , customer_id , DATEADD(day,1,stay_date) as stay_date, end_date
from rcte
where DATEADD(day,1,stay_date) <= end_date
)
select * from (
select hotel_id,stay_date,COUNT(*) as no_of_guests 
, rank() over(partition by hotel_id order by COUNT(*) desc) as rn
from rcte
group by hotel_id,stay_date
) a
where rn=1;

with cte as (
select hotel_id , customer_id 
,stay_start_date as start_date , DATEADD(day,number_of_nights-1,stay_start_date) as end_date
from hotel_bookings
)
select cte.hotel_id,cte.customer_id , cal_date as stay_date
from cte 
inner join master.dbo.calender_dim cal on cal.cal_date between cte.start_date and cte.end_date
--where hotel_id=107 and customer_id=335

--calculate the occupancy rate 
--(percentage of rooms booked in respect of total rooms available) for each hotel for each month

101- 27 

jan 
1 27 -> 15 -> 15/27 
2 27 -> 10 -> 10/27 -
3 27 -> 25
...
31 27 -> 20

1- 500 / 27*31 
2- 10 / 27

with cte as (
select hotel_id , customer_id 
,stay_start_date as start_date , DATEADD(day,number_of_nights-1,stay_start_date) as end_date
from hotel_bookings
)
, cte2 as (
select cte.hotel_id ,cal_date as stay_date, COUNT(*) as no_of_guests,h.capacity 
from cte 
inner join master.dbo.calender_dim cal on cal.cal_date between cte.start_date and cte.end_date
inner join hotels h on cte.hotel_id=h.id
where hotel_id=101 
group by cte.hotel_id,cal_date ,h.capacity
)
select hotel_id, MONTH(stay_date) as stay_month , SUM(no_of_guests)*100.0/SUM(capacity) as ocr
from cte2
group by 
hotel_id, MONTH(stay_date);


with cte as (
select hotel_id , customer_id 
,stay_start_date as start_date , DATEADD(day,number_of_nights-1,stay_start_date) as end_date
from hotel_bookings
)
, cte2 as (
select cte.hotel_id ,cal_date as stay_date, COUNT(*) as no_of_guests,h.capacity 
from cte 
inner join master.dbo.calender_dim cal on cal.cal_date between cte.start_date and cte.end_date
inner join hotels h on cte.hotel_id=h.id
where hotel_id=101 
group by cte.hotel_id,cal_date ,h.capacity
)
select * from cte2 where hotel_id=101 and MONTH(stay_date)=9

sep 
1
2
3
4


29> no guest
30
1 20 27
2 15 27

5 0 27

--14- 	find customers who stayed in atleast 3 distinct hotel in a same month
--Display  customer name , month and no of bookings.
select customer_id, MONTH(stay_start_date) as month_stay, COUNT(distinct hotel_id) as cnt
from hotel_bookings
group by customer_id ,MONTH(stay_start_date)
having COUNT(distinct hotel_id)>=3
order by cnt desc

customer 1 sep 3 distintc hotel

--13-	find customers who never did any booking			

select * from customers
where customer_id not in (select customer_id from hotel_bookings)

select * from customers c
where not exists (select 1 from hotel_bookings h where c.customer_id=h.customer_id)
















--order by no_of_guests desc


--107	335	2024-09-21	2024-09-25




























