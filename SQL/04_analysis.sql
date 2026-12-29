-- 04_analysis.sql
-- Rows in each table; number of return transactions
SELECT 'customer' AS table_name, COUNT(*) AS row_count FROM customer
UNION ALL
SELECT 'prod_cat_info', COUNT(*) FROM prod_cat_info
UNION ALL
SELECT 'transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'return_transactions', COUNT(*) FROM transactions WHERE is_return = 1;
/*
	Customer - 5647 Rows
	Transactions - 23040 Rows
	Prod_cat_info - 23 Rows
	Return_transactions - 2164 Rows
*/

-- Time range covered in days, months and years
SELECT 
    MIN(tran_date) AS start_date,
    MAX(tran_date) AS end_date,
    DATEDIFF(MAX(tran_date), MIN(tran_date)) AS total_days,
    ROUND(DATEDIFF(MAX(tran_date), MIN(tran_date)) / 30.4375, 1) AS total_months,
    ROUND(DATEDIFF(MAX(tran_date), MIN(tran_date)) / 365.25, 2) AS total_years
FROM transactions;
/*
	start_date		end_date		total_days		total_months	total_years
	2011-01-25		2014-02-28		1130			37.1			3.09
*/

-- Which category does "DIY" belong to?
SELECT prod_cat, prod_subcat 
FROM prod_cat_info 
WHERE prod_subcat = 'DIY';
 /*
	prod_cat		prod_subcat
	Books			DIY
*/

-- Most used channel (Store_type)
SELECT 
    store_type, 
    COUNT(*) AS total_transactions,
    ROUND(SUM(total_amt), 2) AS net_revenue
FROM transactions
GROUP BY store_type
ORDER BY total_transactions DESC
LIMIT 1;
/*	
	store_type		total_transactions		net_revenue
	e-Shop			9304					19842623.13
*/

-- Male vs female customer count city with the most customers
SELECT 
    COALESCE(gender, 'Unknown') AS gender, 
    COUNT(*) AS customer_count
FROM customer
GROUP BY gender;
/*
 gender		customer_count
 F			2753
 M			2892
 Unknown	2
*/

-- city with the most customers
SELECT 
    city_code, 
    COUNT(*) AS customer_count
FROM customer
GROUP BY city_code
ORDER BY customer_count DESC
LIMIT 1;
/* 
	city_code	customer_count
	3			595
*/

-- 6. Subcategories under Books
SELECT prod_subcat 
FROM prod_cat_info 
WHERE prod_cat = 'Books';
/*
	prod_subcat
    Comics
	DIY
	Fiction
	Non-Fiction
	Children
	Academic
*/

--  maximum quantity ever ordered
SELECT MAX(qty) AS max_quantity_ordered 
FROM transactions;
/*
	max_quantity_ordered
	5
*/

-- Net revenue from Electronics + Books
SELECT 
    ROUND(SUM(t.total_amt), 2) AS net_revenue
FROM transactions t
JOIN prod_cat_info p 
    ON t.prod_cat_code = p.prod_cat_code 
   AND t.prod_subcat_code = p.prod_sub_cat_code
WHERE p.prod_cat IN ('Electronics', 'Books');
/*
	net_revenue
	23563298.46
*/

-- Customers with more than 10 (non-return) transactions
SELECT 
    cust_id, 
    COUNT(*) AS purchase_count
FROM transactions
WHERE is_return = 0
GROUP BY cust_id
HAVING COUNT(*) > 10;
/*	
    cust_id		purchase_count
	266794		11
	270535		11
	270803		11
	272741		11
	273014		11
	274227		11
*/

-- Electronics + Clothing revenue at Flagship stores
SELECT 
    ROUND(SUM(t.total_amt), 2) AS net_revenue
FROM transactions t
JOIN prod_cat_info p 
    ON t.prod_cat_code = p.prod_cat_code 
   AND t.prod_subcat_code = p.prod_sub_cat_code
WHERE t.store_type = 'Flagship store'
  AND p.prod_cat IN ('Electronics', 'Clothing');
/*
 	net_revenue
	3409559.27 
*/

  -- Revenue from male customers in Electronics, by subcategory
  SELECT 
    p.prod_subcat,
    ROUND(SUM(t.total_amt), 2) AS male_net_revenue
FROM transactions t
JOIN customer c 
    ON t.cust_id = c.customer_id
JOIN prod_cat_info p 
    ON t.prod_cat_code = p.prod_cat_code 
   AND t.prod_subcat_code = p.prod_sub_cat_code
WHERE c.gender = 'M' 
  AND p.prod_cat = 'Electronics'
GROUP BY p.prod_subcat
ORDER BY male_net_revenue DESC;
/*
	prod_subcat			male_net_revenue
	Mobiles				1197531.60
	Cameras				1172702.25
	Audio and video		1138983.17
	Personal Appliances	1110717.27
	Computers			1091417.34
*/

-- Store type with the highest sales value and quantity
SELECT 
    store_type,
    ROUND(SUM(total_amt), 2) AS net_sales_amt,
    SUM(qty) AS net_quantity
FROM transactions
GROUP BY store_type
ORDER BY net_sales_amt DESC, net_quantity DESC
LIMIT 1;
/*
	store_type		net_sales_amt		net_quantity
	e-Shop			19842623.13			22790
*/

-- Advanced SQL
-- Top Customers per City (RANK Window Function)
WITH customer_spend AS (
    SELECT
        c.city_code,
        c.customer_id,
        ROUND(SUM(t.total_amt), 2) AS net_spend,
        RANK() OVER (
            PARTITION BY c.city_code
            ORDER BY SUM(t.total_amt) DESC
        ) AS city_rank
    FROM customer c
    JOIN transactions t
        ON c.customer_id = t.cust_id
    WHERE c.city_code IS NOT NULL
    GROUP BY c.city_code, c.customer_id
)
SELECT
    city_code,
    customer_id,
    net_spend,
    city_rank
FROM customer_spend
WHERE city_rank <= 3
ORDER BY city_code, city_rank;
/*
	city_code	customer_id		net_spend	city_rank
	1			273398			27674.73	1
	1			272416			27216.15	2
	1			266841			26939.90	3
	2			273140			35861.67	1
	2			274306			27643.79	2
	2			272482			27609.53	3
	3			274747			30512.37	1
	3			272633			30482.53	2
	3			269168			29063.71	3
	4			270131			28269.22	1
	4			269451			27338.81	2
	4			269125			26747.63	3
	5			270908			32401.92	1
	5			267634			30081.42	2
	5			273913			29299.08	3
	6			272799			31336.70	1
	6			274227			31119.01	2
	6			271498			30493.58	3
	7			270535			31969.86	1
	7			272428			29597.43	2
	7			272741			29264.82	3
	8			274948			33158.84	1
	8			274923			29777.54	2
	8			274787			27721.14	3
	9			271834			41510.43	1
	9			267832			28343.25	2
	9			272518			28142.14	3
	10			272354			33954.44	1
	10			267419			33828.47	2
	10			270561			27705.67	3
*/

-- Month-on-Month (MoM) Revenue Growth (LAG Window Function)
WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(tran_date, '%Y-%m') AS sales_month,
        ROUND(SUM(total_amt), 2) AS net_revenue
    FROM transactions
    GROUP BY DATE_FORMAT(tran_date, '%Y-%m')
)
SELECT
    sales_month,
    net_revenue,
    LAG(net_revenue, 1) OVER (ORDER BY sales_month) AS prev_month_revenue,
    ROUND(
        (net_revenue - LAG(net_revenue, 1) OVER (ORDER BY sales_month))
        / NULLIF(ABS(LAG(net_revenue, 1) OVER (ORDER BY sales_month)), 0) * 100,
        2
    ) AS mom_growth_pct
FROM monthly_revenue
ORDER BY sales_month;
/*
	sales_month		net_revenue		prev_month_revenue		mom_growth_pct
	2011-01			337307.88		
	2011-02			1087283.54		337307.88				222.34
	2011-03			1376537.18		1087283.54				26.60
	2011-04			1379838.92		1376537.18				0.24
	2011-05			1174157.53		1379838.92				-14.91
	2011-06			1226771.00		1174157.53				4.48
	2011-07			1310933.33		1226771.00				6.86
	2011-08			1230637.40		1310933.33				-6.13
	2011-09			1437136.48		1230637.40				16.78
	2011-10			1399860.41		1437136.48				-2.59
	2011-11			1450866.11		1399860.41				3.64
	2011-12			1332084.13		1450866.11				-8.19
	2012-01			1207435.71		1332084.13				-9.36
	2012-02			1306702.28		1207435.71				8.22
	2012-03			1440357.56		1306702.28				10.23
	2012-04			1214127.59		1440357.56				-15.71
	2012-05			1351648.16		1214127.59				11.33
	2012-06			1295998.15		1351648.16				-4.12
	2012-07			1246654.37		1295998.15				-3.81
	2012-08			1325005.50		1246654.37				6.28
	2012-09			1320331.35		1325005.50				-0.35
	2012-10			1413123.73		1320331.35				7.03
	2012-11			1379593.61		1413123.73				-2.37
	2012-12			1417278.53		1379593.61				2.73
	2013-01			1378639.99		1417278.53				-2.73
	2013-02			1194731.53		1378639.99				-13.34
	2013-03			1465626.70		1194731.53				22.67
	2013-04			1276018.64		1465626.70				-12.94
	2013-05			1286049.83		1276018.64				0.79
	2013-06			1254308.71		1286049.83				-2.47
	2013-07			1226628.46		1254308.71				-2.21
	2013-08			1397714.50		1226628.46				13.95
	2013-09			1339146.19		1397714.50				-4.19
	2013-10			1368587.81		1339146.19				2.20
	2013-11			1269408.53		1368587.81				-7.25
	2013-12			1257120.93		1269408.53				-0.97
	2014-01			1500564.59		1257120.93				19.37
	2014-02			735078.05		1500564.59				-51.01
*/

-- RFM Customer Segmentation (NTILE(5))
WITH anchor AS (
    SELECT MAX(tran_date) AS max_date
    FROM transactions
),
rfm_base AS (
    SELECT
        t.cust_id,
        DATEDIFF(a.max_date, MAX(t.tran_date)) AS recency_days,
        COUNT(CASE WHEN t.is_return = 0 THEN 1 END) AS frequency,
        SUM(t.total_amt) AS monetary
    FROM transactions t
    CROSS JOIN anchor a
    GROUP BY t.cust_id, a.max_date
),
rfm_scores AS (
    SELECT
        cust_id,
        recency_days,
        frequency,
        ROUND(monetary, 2) AS monetary,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,  -- 5 = most recent
        NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,      -- 5 = most frequent
        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score        -- 5 = highest spend
    FROM rfm_base
)
SELECT
    cust_id,
    recency_days,
    frequency,
    monetary,
    r_score,
    f_score,
    m_score,
    CONCAT(r_score, f_score, m_score) AS rfm_cell,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN f_score >= 3 AND m_score >= 3 THEN 'Loyal'
        WHEN r_score <= 2 AND f_score >= 3 THEN 'At-risk'
        ELSE 'Lost'
    END AS segment
FROM rfm_scores
ORDER BY r_score DESC, f_score DESC, m_score DESC;
/*
	5506 row(s) returned
*/

-- Return Rate by Category
SELECT
    p.prod_cat,
    SUM(CASE WHEN t.qty < 0 THEN 1 ELSE 0 END) AS return_count,
    SUM(CASE WHEN t.qty > 0 THEN 1 ELSE 0 END) AS sale_count,
    ROUND(
        SUM(CASE WHEN t.qty < 0 THEN 1.0 ELSE 0.0 END)
        / NULLIF(SUM(CASE WHEN t.qty > 0 THEN 1.0 ELSE 0.0 END), 0) * 100,
        2
    ) AS return_rate_pct
FROM transactions t
JOIN (
    SELECT DISTINCT prod_cat_code, prod_cat
    FROM prod_cat_info
) p
    ON t.prod_cat_code = p.prod_cat_code
GROUP BY p.prod_cat
ORDER BY return_rate_pct DESC;
/*
prod_cat 			return_count 	sale_count 		return_rate_pct
Bags				208				1789			11.63
Footwear			288				2708			10.64
Clothing			284				2676			10.61
Books				580				5486			10.57
Home and kitchen	394				3732			10.56
Electronics			410				4485			9.14
*/

-- Cohort Analysis: First-Purchase Month x Months Active
WITH cohort_base AS (
    SELECT
        cust_id,
        DATE_FORMAT(MIN(tran_date), '%Y-%m-01') AS cohort_month
    FROM transactions
    WHERE is_return = 0
    GROUP BY cust_id
),
cohort_activity AS (
    SELECT
        t.cust_id,
        cb.cohort_month,
        PERIOD_DIFF(
            DATE_FORMAT(t.tran_date, '%Y%m'),
            DATE_FORMAT(cb.cohort_month, '%Y%m')
        ) AS months_active
    FROM transactions t
    JOIN cohort_base cb
        ON t.cust_id = cb.cust_id
    WHERE t.is_return = 0
)
SELECT
    cohort_month,
    months_active,
    COUNT(DISTINCT cust_id) AS active_customers
FROM cohort_activity
GROUP BY cohort_month, months_active
ORDER BY cohort_month, months_active;
/*
	737 row(s) returned
*/