SELECT * FROM customers;
SELECT * FROM transactions;

# Пункт 1.
SELECT 
    ID_client,
    -- 1. Средний чек клиента за весь период
    ROUND(SUM(Sum_payment) / COUNT(DISTINCT Id_check), 2) AS avg_check_year,
    
    -- 2. Средняя сумма покупок за месяц 
    ROUND(SUM(Sum_payment) / 12, 2) AS avg_amount_per_month,
    
    -- 3. Количество всех операций (транзакций) по клиенту за период с 01.06.2015 по 01.06.2016
    COUNT(Id_check) AS total_operations_count

FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12
ORDER BY total_operations_count DESC;

# Пункт 2.
# a), b), c), d)
SELECT 
    -- Выводим месяц
    DATE_FORMAT(t.date_new, '%Y-%m') AS `Месяц`,
    
    -- 1) Средняя сумма чека в месяц (Вся сумма месяца / Количество уникальных чеков)
    ROUND(SUM(t.Sum_payment) / COUNT(DISTINCT t.Id_check), 2) AS `a) Средняя сумма чека в месяц`,
    
    -- 2) Среднее количество операций в месяц
    ROUND(COUNT(t.Id_check) / COUNT(DISTINCT t.ID_client), 2) AS `b) Среднее количество операций в месяц`,
    
    -- 3) Количество клиентов, которые совершали операции в этом месяце
    COUNT(DISTINCT t.ID_client) AS `c) Среднее кол-во клиентов`,
    
    -- 4) Доля операций и выручки за месяц от годовых (Просто делим на сумму всего года)
    ROUND(COUNT(t.Id_check) * 100.0 / (SELECT COUNT(*) FROM transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'), 2) AS `d) Доля операций за год, %`,
    ROUND(SUM(t.Sum_payment) * 100.0 / (SELECT SUM(Sum_payment) FROM transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'), 2) AS `d) Доля в месяц от общей суммы операций, %`

FROM transactions t
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY DATE_FORMAT(t.date_new, '%Y-%m')
ORDER BY `Месяц`;

# e) % соотношение M/F/NA в каждом месяце с их долей затрат
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS `Месяц`,
    -- Заменяем NULL на 'NA'
    IFNULL(c.Gender, 'NA') AS `Пол`,
    
    -- 1. Клиенты и их процент внутри месяца
    COUNT(DISTINCT t.ID_client) AS `Кол-во клиентов`,
    ROUND(COUNT(DISTINCT t.ID_client) * 100.0 / monthly_totals.total_clients, 2) AS `% клиентов в месяце`,
    
    -- 2. Затраты и их процент внутри месяца
    ROUND(SUM(t.Sum_payment), 2) AS `Сумма затрат`,
    ROUND(SUM(t.Sum_payment) * 100.0 / monthly_totals.total_revenue, 2) AS `Доля затрат в месяце, %`

FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client

-- ПОДЗАПРОС: Заранее считаем общие итоги по месяцам, чтобы убрать ошибку 1055
LEFT JOIN (
    SELECT 
        DATE_FORMAT(t2.date_new, '%Y-%m') AS sub_month,
        COUNT(DISTINCT t2.ID_client) AS total_clients,
        SUM(t2.Sum_payment) AS total_revenue
    FROM transactions t2
    WHERE t2.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(t2.date_new, '%Y-%m')
) AS monthly_totals ON DATE_FORMAT(t.date_new, '%Y-%m') = monthly_totals.sub_month

WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
-- Группируем строго по тем двум полям, которые выводятся без агрегации
GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'), IFNULL(c.Gender, 'NA'), monthly_totals.total_clients, monthly_totals.total_revenue
ORDER BY `Месяц`, `Пол`;

# Пункт 3.
-- пункт 3 разделен на 2 части:
-- 1-ая часть - сумма и количество операций за весь период
SELECT 
    -- Формируем возрастные группы с шагом 10 лет
    CASE 
        WHEN c.Age IS NULL THEN 'Нет данных'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', (FLOOR(c.Age / 10) * 10) + 9)
    END AS `Возрастная группа`,
    
    -- Считаем общую сумму операций
    ROUND(SUM(t.Sum_payment), 2) AS `Сумма операций`,
    
    -- Считаем общее количество операций
    COUNT(t.Id_check) AS `Количество операций`

FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY 
    CASE 
        WHEN c.Age IS NULL THEN 'Нет данных'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', (FLOOR(c.Age / 10) * 10) + 9)
    END
ORDER BY `Возрастная группа`;

-- 2-ая часть - средние показатели и % поквартально
SELECT 
    -- Выводим Квартал (например, 2015-3, 2016-1)
    CONCAT(YEAR(t.date_new), '-', QUARTER(t.date_new)) AS `Квартал`,
    
    -- Выводим Возрастную группу
    CASE 
        WHEN c.Age IS NULL THEN 'Нет данных'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', (FLOOR(c.Age / 10) * 10) + 9)
    END AS `Возрастная группа`,
    
    -- 1. Средние показатели группы в квартале
    ROUND(AVG(t.Sum_payment), 2) AS `Средняя сумма операций`,
    ROUND(COUNT(t.Id_check) / COUNT(DISTINCT t.ID_client), 2) AS `Среднее кол-во операций`,
    
    -- 2. Расчет ДОЛИ (%) от общих показателей КВАРТАЛА
    ROUND(SUM(t.Sum_payment) * 100.0 / quarterly_totals.total_revenue, 2) AS `Доля затрат в квартале, %`,
    ROUND(COUNT(t.Id_check) * 100.0 / quarterly_totals.total_operations, 2) AS `Доля операций в квартале, %`

FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client

-- ПОДЗАПРОС: Считаем общие итоги по каждому кварталу, чтобы высчитать %
LEFT JOIN (
    SELECT 
        CONCAT(YEAR(t2.date_new), '-', QUARTER(t2.date_new)) AS sub_quarter,
        SUM(t2.Sum_payment) AS total_revenue,
        COUNT(t2.Id_check) AS total_operations
    FROM transactions t2
    WHERE t2.date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY CONCAT(YEAR(t2.date_new), '-', QUARTER(t2.date_new))
) AS quarterly_totals ON CONCAT(YEAR(t.date_new), '-', QUARTER(t.date_new)) = quarterly_totals.sub_quarter

WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'

GROUP BY 
    CONCAT(YEAR(t.date_new), '-', QUARTER(t.date_new)),
    CASE 
        WHEN c.Age IS NULL THEN 'Нет данных'
        ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', (FLOOR(c.Age / 10) * 10) + 9)
    END,
    quarterly_totals.total_revenue,
    quarterly_totals.total_operations

ORDER BY `Квартал`, `Возрастная группа`;