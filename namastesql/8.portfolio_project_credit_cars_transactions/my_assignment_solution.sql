USE analytics_bootcamp;

-- 1. write a query to print top 5 cities with highest spends and their percentage contribution of total credit card spends

-- Cities with highest spends
WITH top5Cities AS (
    SELECT TOP 5
        city,
        SUM(amount) AS total_spend
    FROM credit_card_transcations
    GROUP BY city
    ORDER BY total_spend DESC
),
-- Total spends
totalSpend AS (
    SELECT 
        SUM(CAST(amount AS bigint)) AS total_amount
    FROM credit_card_transcations
)
-- Percentage contribution
SELECT
    t1.city,
    t1.total_spend,
    ROUND((t1.total_spend * 100.0) / t2.total_amount, 2) AS percentage_contribution
FROM top5Cities t1
CROSS JOIN totalSpend t2;


-- 2. write a query to print highest spend month and amount spent in that month for each card type

-- Highest spend month
WITH cardTypeSpend AS (
    SELECT
        card_type,
        FORMAT(transaction_date, 'yyyy-MM') AS year_month,
        SUM(CAST(amount AS bigint)) AS total_spend
    FROM credit_card_transcations
    GROUP BY card_type,  FORMAT(transaction_date, 'yyyy-MM')
),
-- Ranking
rankedCardTypeSpend AS (
    SELECT
        *,
        DENSE_RANK() OVER (PARTITION BY card_type ORDER BY total_spend DESC) AS rnk
    FROM cardTypeSpend
)
-- Output
SELECT 
    card_type,
    year_month,
    total_spend
FROM rankedCardTypeSpend
WHERE rnk = 1
ORDER BY card_type;


-- 3. Write a query to print the transaction details(all columns from the table) for each card type when it reaches a cumulative of 1000000 total spends(We should have 4 rows in the o/p one for each card type)

-- Total spends by card type
WITH cardTypeSpend AS (
    SELECT
        *,
        SUM(amount) OVER (PARTITION BY card_type ORDER BY transaction_date, transaction_id) AS total_spend 
    FROM credit_card_transcations
),

-- Ranking
rankedCardTypeSpend AS (
    SELECT
        *,
        RANK() OVER(PARTITION BY card_type ORDER BY total_spend DESC) AS rnk
    FROM cardTypeSpend
    WHERE total_spend >= 1000000
)
-- Output
SELECT
    transaction_id,
    transaction_date,
    city,
    card_type,
    exp_type,
    amount,
    total_spend
FROM rankedCardTypeSpend
WHERE rnk = 1;

-- 4. Write a query to find city which had lowest percentage spend for gold card type

SELECT TOP 1
    city,
    ROUND(SUM(CASE WHEN card_type = 'Gold'
            THEN CAST(amount AS BIGINT)
            ELSE 0
        END) * 100.0 / SUM(CAST(amount AS BIGINT)), 2) AS gold_percentage
FROM credit_card_transcations
GROUP BY city
HAVING SUM(CASE WHEN card_type = 'Gold' THEN 1 ELSE 0 END) > 0 -- there are cities without gold card spends as well, so we need to filter them 
ORDER BY gold_percentage ASC;

-- 5. Write a query to print 3 columns:  city, highest_expense_type , lowest_expense_type (example format : Delhi , bills, Fuel)

-- Total spend by expense type by city
WITH spendByExpTypeByCity AS (
    SELECT
        city,
        exp_type,
        SUM(amount) AS total_spend
    FROM credit_card_transcations
    GROUP BY city, exp_type
),

rankedSpendByExpTypeByCity AS (
    SELECT
        *,
        RANK() OVER(PARTITION BY city ORDER BY total_spend DESC) AS highest_ranks,
        RANK() OVER(PARTITION BY city ORDER BY total_spend ASC) AS lowest_ranks
    FROM spendByExpTypeByCity
)

SELECT
    city,
    MAX(
        CASE
            WHEN highest_ranks = 1 THEN exp_type
        END
    ) AS highest_expense_type,
    MAX(
        CASE
            WHEN lowest_ranks = 1 THEN exp_type
        END
    ) AS lowest_expense_type
FROM rankedSpendByExpTypeByCity
GROUP BY city;

-- 6. Write a query to find percentage contribution of spends by females for each expense type
SELECT
    exp_type,
    ROUND(SUM(CASE WHEN gender = 'F' THEN amount END) * 100.0 / SUM(CAST(amount AS bigint)), 2) AS percentage_female_spend
FROM credit_card_transcations
GROUP BY exp_type
ORDER BY percentage_female_spend DESC;

-- 7. which card and expense type combination saw highest month over month growth in Jan-2014

-- Total spend by card type, expense type and month
WITH spendByCardExpTypeMonth AS (
    SELECT
        card_type,
        exp_type,
        FORMAT(transaction_date, 'yyyy-MM') AS year_month,
        SUM(amount) AS total_spend
    FROM credit_card_transcations
    GROUP BY card_type, exp_type, FORMAT(transaction_date, 'yyyy-MM')
),

-- Previous month spend
prevMonthSpend AS (
    SELECT
        *,
        LAG(total_spend, 1, 0) OVER(PARTITION BY card_type, exp_type ORDER BY year_month) AS prev_month_spend
    FROM spendByCardExpTypeMonth
)

-- Output
SELECT TOP 1
    *,
    (total_spend - prev_month_spend) AS mom_growth
FROM prevMonthSpend
WHERE year_month = '2014-01'
ORDER BY mom_growth DESC;

-- 8. during weekends which city has highest total spend to total no of transcations ratio 
SELECT
    city,
    SUM(amount) * 1.0 / COUNT(1) AS ratio
FROM credit_card_transcations
WHERE DATEPART(WEEKDAY, transaction_date) IN (1, 7)
GROUP BY city
ORDER BY ratio DESC;

-- 9. which city took least number of days to reach its 500th transaction after the first transaction in that city

-- assigned row number to identify the 500th transaction
WITH rankedTransactions AS (
    SELECT
        *,
        ROW_NUMBER() OVER(PARTITION BY city ORDER BY transaction_date, transaction_id) AS rnk
    FROM credit_card_transcations
)

-- Output
SELECT TOP 1
    city,
    DATEDIFF(DAY, MIN(transaction_date), MAX(transaction_date)) AS date_diff
FROM rankedTransactions
WHERE rnk = 1 OR rnk = 500
GROUP BY city
HAVING COUNT(1) = 2
ORDER BY date_diff ASC;
