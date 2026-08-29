-- 1. write a sql to find top 5 customers who did most number booking in the same city where they live. 
-- Display customer id and percent of those bookings compare to total number of bookings done by them.
SELECT TOP 5
    t1.customer_id,
    COUNT(*) AS total_bookings,
    COUNT(CASE WHEN t2.city_id = t3.city_id THEN 1 END) AS booking_in_same_city,
    ROUND(
        COUNT(
            CASE
                WHEN t2.city_id = t3.city_id THEN 1
            END
        ) * 100.0 / COUNT(*),
        2
     ) AS percentage_of_bookings_in_same_city
FROM hotel_booking t1
INNER JOIN hotels t2
ON t1.hotel_id = t2.id
INNER JOIN  customers t3
ON t1.customer_id = t3.customer_id
GROUP BY t1.customer_id
ORDER BY booking_in_same_city DESC,percentage_of_bookings_in_same_city DESC;

-- 2. write a sql to find percent contribution by females in terms of revenue and no of bookings for each hotel
SELECT
    t1.hotel_id,
    SUM(
        CASE
            WHEN t2.gender = 'F' THEN t1.number_of_nights * t1.per_night_rate
        END
    ) * 100.0 / SUM(t1.number_of_nights * t1.per_night_rate) AS female_revenue_percent,
    SUM(
        CASE
            WHEN t2.gender = 'F' THEN t1.number_of_nights
        END
    ) * 100.0 / SUM(t1.number_of_nights) AS female_booking_percent
FROM hotel_booking t1
INNER JOIN customers t2
ON t1.customer_id = t2.customer_id
GROUP BY t1.hotel_id
ORDER BY female_revenue_percent DESC, female_booking_percent DESC;

-- 3. for each hotel find number of bookings for customers who visit from a different state (GOOD QUESTION) 

-- we get customers state
WITH customerState AS 
(
    SELECT
        t1.customer_id,
        t2.state
    FROM customers t1
    INNER JOIN cities t2
    ON t1.city_id = t2.id
),
-- we get hotels state
hotelsState AS
(
    SELECT
        t1.id AS hotel_id,
        t2.state
    FROM hotels t1
    INNER JOIN cities t2
    ON t1.city_id = t2.id
)
-- final query
SELECT
    t1.hotel_id,
    COUNT(*) AS no_of_bookings
FROM hotel_booking t1
INNER JOIN customerState t2
ON t1.customer_id = t2.customer_id
INNER JOIN hotelsState t3
ON t1.hotel_id = t3.hotel_id
WHERE t2.state != t3.state
GROUP BY t1.hotel_id
ORDER BY t1.hotel_id;

-- 4. for each hotel find the date when occupancy was maximum (a customer should not be considered in hotel on the checkout date) (GOOD QUESTION)

-- we explode out the hotel booking table using recursive cte
WITH CTE AS
(
    SELECT
        hotel_id,
        customer_id,
        stay_start_date AS start_date,
        DATEADD(DAY, number_of_nights - 1, stay_start_date) AS end_date  --  we need to exclude the checkout date
    FROM hotel_booking
),

RCET AS
(
    -- This is my anchor point
    SELECT
        hotel_id,
        customer_id,
        start_date,
        end_date
    FROM CTE

    UNION ALL

    -- This is my recursive part
    SELECT
        hotel_id,
        customer_id,
        DATEADD(DAY, 1, start_date),
        end_date
    FROM RCET
    WHERE DATEADD(DAY, 1, start_date) <= end_date
),

-- rank the dates based on number of guests
datesRanked AS
(
    SELECT
        hotel_id,
        start_date,
        COUNT(*) AS no_of_guests,
        DENSE_RANK() OVER(
            PARTITION BY
                hotel_id
            ORDER BY
                COUNT(*) DESC
        ) AS rnk
    FROM RCET
    GROUP BY hotel_id, start_date
)

-- we get the date when occupancy was maximum
SELECT
    hotel_id,
    start_date,
    no_of_guests
FROM datesRanked
WHERE rnk = 1
ORDER BY no_of_guests DESC;

-- 5. find customers who have booked hotels in atleast 3 different states
SELECT
    t1.customer_id
FROM hotel_booking t1
JOIN hotels t2 ON t1.hotel_id = t2.id
JOIN cities t3 ON t2.city_id = t3.id
GROUP BY t1.customer_id
HAVING COUNT(DISTINCT t3.state) >= 3;

-- 6. calculate the occupancy rate (percentage of rooms booked in respect of total rooms available) for each hotel for each month (Good Question)

-- occupancy rate = total rooms booked per month / total rooms available per month

-- first we will explode out the hotel booking table using recursive cte

WITH CTE AS
(
    SELECT
        hotel_id,
        customer_id,
        stay_start_date AS start_date,
        DATEADD(DAY, number_of_nights - 1, stay_start_date) AS end_date
    FROM hotel_booking
),

RCTE AS
(
    SELECT
        hotel_id,
        customer_id,
        start_date,
        end_date
    FROM CTE 

    UNION ALL

    SELECT
        hotel_id,
        customer_id,
        DATEADD(DAY, 1, start_date),
        end_date
    FROM RCTE
    WHERE DATEADD(DAY, 1, start_date) <= end_date
)

SELECT
    hotel_id,
    DATEPART(MONTH, start_date) AS booking_month,
    COUNT(*) * 100.0 / SUM(t2.capacity_no_of_rooms) AS occupancy_rate
FROM RCTE t1
JOIN hotels t2 ON t1.hotel_id = t2.id
GROUP BY
    hotel_id,
    DATEPART(MONTH, start_date)
ORDER BY
    hotel_id,
    occupancy_rate DESC;

-- 7. for each hotel find dates when they were fully occupied (a customer should not be considered in hotel on the checkout date) (Good Question)
-- fully occupied means all rooms are booked for a particular day

-- first we will explode out the hotel booking table using recursive cte

WITH CTE AS 
(
    SELECT
        hotel_id,
        customer_id,
        stay_start_date AS start_date,
        DATEADD(DAY, number_of_nights - 1, stay_start_date) AS end_date
    FROM hotel_booking 
),

RCTE AS 
(
    SELECT
        hotel_id,
        customer_id,
        start_date,
        end_date
    FROM CTE

    UNION ALL

    SELECT
        hotel_id,
        customer_id,
        DATEADD(DAY, 1, start_date),
        end_date
    FROM RCTE
    WHERE DATEADD(DAY, 1, start_date) <= end_date
)

SELECT
    t1.hotel_id,
    t1.start_date,
    t2.capacity_no_of_rooms,
    COUNT(*) AS total_rooms_booked
FROM RCTE t1
JOIN hotels t2 ON t1.hotel_id = t2.id
GROUP BY
    t1.hotel_id,
    t1.start_date,
    t2.capacity_no_of_rooms
HAVING COUNT(*) = t2.capacity_no_of_rooms;
    


-- 8. which booking channel has generated highest sales for each hotel in each month
SELECT
    hotel_id,
    booking_channel,
    ROUND(SUM(number_of_nights * per_night_rate), 2) AS revenue
FROM hotel_booking
GROUP BY
    hotel_id,
    booking_channel
ORDER BY
    hotel_id,
    revenue DESC;

-- 9. find percent share of number of bookings by each booking channel
SELECT
    hotel_id,
    booking_channel,
    COUNT(*) AS no_of_bookings_per_channel,
    SUM(COUNT(*)) OVER(PARTITION BY hotel_id) AS total_bookings_per_hotel,
    ROUND(CAST(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(PARTITION BY hotel_id) AS DECIMAL(10, 2)), 2) AS percentage_share
FROM hotel_booking
GROUP BY
    hotel_id,
    booking_channel
ORDER BY
    hotel_id,
    no_of_bookings_per_channel DESC;

-- 10. for each hotel find the total revenue generated by millenials(born between 1980 and 1996) and  gen z (born after 1996)
SELECT
    t1.hotel_id,
    CASE
        WHEN DATEPART(YEAR, t2.dob) BETWEEN 1980 AND 1996 THEN 'millenials'
        WHEN DATEPART(YEAR, t2.dob) > 1996 THEN 'gen z'
    END AS age_group,
    ROUND(SUM(t1.number_of_nights * t1.per_night_rate), 2) AS total_revenue
FROM hotel_booking t1
JOIN customers t2 ON t1.customer_id = t2.customer_id
WHERE 
    DATEPART(YEAR, t2.dob) BETWEEN 1980 AND 1996
    OR DATEPART(YEAR, t2.dob) > 1996
GROUP BY 
    t1.hotel_id,
    CASE
        WHEN DATEPART(YEAR, t2.dob) BETWEEN 1980 AND 1996 THEN 'millenials'
        WHEN DATEPART(YEAR, t2.dob) > 1996 THEN 'gen z'
    END
ORDER BY t1.hotel_id, total_revenue DESC;


-- 11. For each hotel find  the average stay duration
SELECT
    hotel_id,
    AVG(number_of_nights * 1.0) AS avg_stay_duration
FROM hotel_booking
GROUP BY hotel_id
ORDER BY hotel_id;

-- 12. find the average number of days customers book in advance for each hotel.
SELECT
    hotel_id,
    AVG(DATEDIFF(DAY, booking_date, stay_start_date) * 1.0) AS avg_advanced_booked_days
FROM hotel_booking
GROUP BY hotel_id
ORDER BY 
    hotel_id, 
    avg_advanced_booked_days DESC;

-- 13. find customers who never did any booking
SELECT
    t1.customer_id
FROM customers t1
LEFT JOIN hotel_booking
ON t1.customer_id = hotel_booking.customer_id
WHERE hotel_booking.customer_id IS NULL;

-- 14. find customers who stayed in atleast 3 distinct hotel in a same month. Display  customer id , month and no of bookings.
SELECT
    customer_id,
    DATEPART(MONTH, stay_start_date) AS month,
    COUNT(DISTINCT hotel_id) AS no_of_hotels
FROM hotel_booking
GROUP BY
    customer_id,
    DATEPART(MONTH, stay_start_date)
HAVING COUNT(DISTINCT hotel_id) >= 3
ORDER BY
    customer_id,
    month,
    no_of_hotels DESC;
