use my_project;

select * from transactions_info limit 20;
select * from customer_info limit 20;

-- 1 задача
WITH date_filtered AS (
    SELECT *
    FROM transactions_info
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
),

monthly_activity AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m-01') AS month_start
    FROM date_filtered
    GROUP BY ID_client, month_start
),

clients_full_year AS (
    SELECT 
        ID_client
    FROM monthly_activity
    GROUP BY ID_client
    HAVING COUNT(DISTINCT month_start) = 12
),

aggregated_data AS (
    SELECT 
        t.ID_client,
        COUNT(*) AS total_operations,
        SUM(t.Sum_payment) AS total_payment,
        SUM(t.Count_products) AS total_products
    FROM date_filtered t
    INNER JOIN clients_full_year cfy ON t.ID_client = cfy.ID_client
    GROUP BY t.ID_client
)

SELECT 
    a.ID_client,
    ROUND(a.total_payment / NULLIF(a.total_products, 0), 2) AS avg_check,
    ROUND(a.total_payment / 12, 2) AS avg_monthly_payment,
    a.total_operations
FROM aggregated_data a
ORDER BY a.ID_client;

-- 2 задача

WITH filtered_data AS (
    SELECT 
        t.*,
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
        c.Gender
    FROM transactions_info t
    JOIN customer_info c ON t.ID_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
),

totals_year AS (
    SELECT 
        COUNT(*) AS total_ops_year,
        SUM(Sum_payment) AS total_sum_year
    FROM filtered_data
),

monthly_stats AS (
    SELECT
        month,
        COUNT(*) AS ops_per_month,
        COUNT(DISTINCT ID_client) AS clients_per_month,
        SUM(Sum_payment) AS sum_payment_month,
        SUM(Count_products) AS total_products,
        ROUND(SUM(Sum_payment) / NULLIF(SUM(Count_products), 0), 2) AS avg_check
    FROM filtered_data
    GROUP BY month
),

gender_monthly AS (
    SELECT
        month,
        Gender,
        COUNT(DISTINCT ID_client) AS clients_gender,
        SUM(Sum_payment) AS sum_gender
    FROM filtered_data
    GROUP BY month, Gender
),

gender_month_totals AS (
    SELECT
        month,
        SUM(COUNT(DISTINCT ID_client)) OVER (PARTITION BY month) AS total_clients_month,
        SUM(SUM(Sum_payment)) OVER (PARTITION BY month) AS total_sum_month
    FROM filtered_data
    GROUP BY month, Gender
)

SELECT 
    ms.month,
    ms.avg_check,
    ms.ops_per_month,
    ms.clients_per_month,
    ROUND(ms.ops_per_month / NULLIF(ty.total_ops_year, 0) * 100, 2) AS op_share_percent,
    ROUND(ms.sum_payment_month / NULLIF(ty.total_sum_year, 0) * 100, 2) AS payment_share_percent,
    gm.Gender,
    ROUND(gm.clients_gender / NULLIF(gmt.total_clients_month, 0) * 100, 2) AS gender_percent_clients,
    ROUND(gm.sum_gender / NULLIF(gmt.total_sum_month, 0) * 100, 2) AS gender_percent_payment

FROM monthly_stats ms
JOIN totals_year ty ON 1=1
JOIN gender_monthly gm ON gm.month = ms.month
JOIN gender_month_totals gmt ON gmt.month = gm.month
ORDER BY ms.month, gm.Gender;

-- 3 задача

WITH filtered_data AS (
    SELECT 
        t.*,
        c.Age,
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
            WHEN c.Age BETWEEN 70 AND 79 THEN '70-79'
            WHEN c.Age BETWEEN 80 AND 89 THEN '80-89'
            ELSE '90+'
        END AS age_group,
        QUARTER(t.date_new) AS quarter,
        YEAR(t.date_new) AS year
    FROM transactions_info t
    JOIN customer_info c ON t.ID_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
),

total_stats AS (
    SELECT
        age_group,
        COUNT(*) AS total_operations,
        SUM(Sum_payment) AS total_payment
    FROM filtered_data
    GROUP BY age_group
),

quarterly_stats AS (
    SELECT
        age_group,
        CONCAT(year, '-Q', quarter) AS year_quarter,
        COUNT(*) AS operations_q,
        SUM(Sum_payment) AS payment_q,
        COUNT(DISTINCT ID_client) AS clients_q
    FROM filtered_data
    GROUP BY age_group, year, quarter
),

quarterly_totals AS (
    SELECT
        CONCAT(year, '-Q', quarter) AS year_quarter,
        COUNT(*) AS total_ops_q,
        SUM(Sum_payment) AS total_pay_q
    FROM filtered_data
    GROUP BY year, quarter
)

SELECT 
    qs.age_group,
    qs.year_quarter,
    ROUND(qs.payment_q / NULLIF(qs.clients_q, 0), 2) AS avg_payment_per_client,
    ROUND(qs.operations_q / NULLIF(qs.clients_q, 0), 2) AS avg_ops_per_client,
    ROUND(qs.operations_q / NULLIF(qt.total_ops_q, 0) * 100, 2) AS percent_ops_q,
    ROUND(qs.payment_q / NULLIF(qt.total_pay_q, 0) * 100, 2) AS percent_payment_q
FROM quarterly_stats qs
JOIN quarterly_totals qt ON qs.year_quarter = qt.year_quarter
ORDER BY qs.age_group, qs.year_quarter;

