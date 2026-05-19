USE customer_final;

#1 пункт
SELECT 
    t.ID_client,
     #1. Средний чек за весь период 
    SUM(t.Sum_payment) / COUNT(t.Id_check) AS avg_check_global,
     #2. Средняя сумма покупок за месяц 
    SUM(t.Sum_payment) / 13 AS avg_amount_per_month,
     #3. Количество всех операций за период
    COUNT(t.Id_check) AS total_operations
FROM transactions t
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.ID_client
#Условие непрерывности: клиент совершал покупки в каждом из 13 календарных месяцев периода
HAVING COUNT(DISTINCT DATE_FORMAT(t.date_new, '%Y-%m')) = 13;

#2 пункт 
WITH global_totals AS (
   
    SELECT 
        COUNT(Id_check) AS total_ops_year,
        SUM(Sum_payment) AS total_sum_year
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
),
monthly_metrics AS (
    
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS month_id,
        COUNT(DISTINCT t.Id_check) AS monthly_checks,      
        SUM(t.Sum_payment) AS monthly_sum,                  
        COUNT(DISTINCT t.ID_client) AS monthly_active_users 
    FROM transactions t
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
),
gender_metrics AS (
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS month_id,
        
        ROUND(COUNT(CASE WHEN c.Gender = 'M' THEN t.Id_check END) * 100.0 / COUNT(t.Id_check), 2) AS pct_ops_M,
        ROUND(COUNT(CASE WHEN c.Gender = 'F' THEN t.Id_check END) * 100.0 / COUNT(t.Id_check), 2) AS pct_ops_F,
        ROUND(COUNT(CASE WHEN c.Gender IS NULL THEN t.Id_check END) * 100.0 / COUNT(t.Id_check), 2) AS pct_ops_NA,
        
        ROUND(SUM(CASE WHEN c.Gender = 'M' THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment), 2) AS pct_sum_M,
        ROUND(SUM(CASE WHEN c.Gender = 'F' THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment), 2) AS pct_sum_F,
        ROUND(SUM(CASE WHEN c.Gender IS NULL THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment), 2) AS pct_sum_NA
    FROM transactions t
    LEFT JOIN customer_final c ON t.ID_client = c.Id_client
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
)
SELECT 
    mm.month_id AS `Месяц`,
    mm.monthly_sum / mm.monthly_checks AS `Средний чек`,
	mm.monthly_checks / mm.monthly_active_users AS `Ср. кол-во операций на клиента`,
    mm.monthly_active_users AS `Кол-во активных клиентов`,
    ROUND(mm.monthly_checks * 100.0 / gt.total_ops_year, 2) AS `Доля операций от года, %`,
    ROUND(mm.monthly_sum * 100.0 / gt.total_sum_year, 2) AS `Доля суммы от года, %`,
   
    gm.pct_ops_M AS `Операции M, %`, gm.pct_ops_F AS `Операции F, %`, gm.pct_ops_NA AS `Операции NA, %`,
    gm.pct_sum_M AS `Затраты M, %`, gm.pct_sum_F AS `Затраты F, %`, gm.pct_sum_NA AS `Затраты NA, %`
FROM monthly_metrics mm
CROSS JOIN global_totals gt
JOIN gender_metrics gm ON mm.month_id = gm.month_id
ORDER BY mm.month_id;

#3 пункт 
WITH client_age_groups AS (
    
    SELECT 
        Id_client,
        CASE 
            WHEN Age IS NULL THEN 'No Data'
            WHEN Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN Age BETWEEN 60 AND 69 THEN '60-69'
            ELSE '70+' 
        END AS age_group
    FROM customer_final
),
global_stats AS (
    
    SELECT 
        COUNT(Id_check) AS total_ops,
        SUM(Sum_payment) AS total_sum
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
)
SELECT 
    cg.age_group AS `Возрастная группа`,
    
    CONCAT(YEAR(t.date_new), ' - Q', QUARTER(t.date_new)) AS `Квартал`,
   
    SUM(t.Sum_payment) AS `Сумма затрат`,
    COUNT(t.Id_check) AS `Количество операций`,
   
    AVG(t.Sum_payment) AS `Средний чек в квартале`,
 
    ROUND(COUNT(t.Id_check) * 100.0 / gs.total_ops, 2) AS `Доля от всех операций года, %`,
    ROUND(SUM(t.Sum_payment) * 100.0 / gs.total_sum, 2) AS `Доля от всех затрат года, %`
FROM transactions t
JOIN client_age_groups cg ON t.ID_client = cg.Id_client
CROSS JOIN global_stats gs
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY cg.age_group, YEAR(t.date_new), QUARTER(t.date_new), gs.total_ops, gs.total_sum
ORDER BY cg.age_group, `Квартал`;