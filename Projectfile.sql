select * from walmartsales;

-- * Task 1  Top Branch by Sales Growth Rate

-- Task 1.1 Branch by Sales Growth Rate

SELECT Branch, round(SUM(Total),2) AS total_sales
FROM Walmartsales
GROUP BY Branch
ORDER BY total_sales DESC;

-- Task 1.2 Monthly Sales Per Branch
SELECT 
    Branch,
    DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m') AS month,
    round(SUM(Total),2) AS total_sales
FROM Walmartsales
GROUP BY Branch, DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m')
ORDER BY Branch, month;


-- Task 1.3: Monthly Growth Rate for Each Branch
WITH monthly_sales AS (
    SELECT 
        Branch,
        DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m') AS month,
        SUM(Total) AS total_sales
    FROM Walmartsales
    GROUP BY Branch, DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m')
),
growth_rate AS (
    SELECT 
        Branch,
        month,
        total_sales,
        LAG(total_sales) OVER (PARTITION BY Branch ORDER BY month) AS prev_month_sales,
        ROUND(
            ((total_sales - LAG(total_sales) OVER (PARTITION BY Branch ORDER BY month)) / 
              LAG(total_sales) OVER (PARTITION BY Branch ORDER BY month)) * 100, 2
        ) AS growth_percentage
    FROM monthly_sales
)
SELECT *
FROM growth_rate
WHERE growth_percentage IS NOT NULL
ORDER BY Branch, month;



-- Task 1.4: Top Branch by Average Growth Rate
WITH monthly_sales AS (
    SELECT 
        Branch,
        DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m') AS month,
        SUM(Total) AS total_sales
    FROM Walmartsales
    GROUP BY Branch, DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%Y-%m')
),
growth_rate AS (
    SELECT 
        Branch,
        ROUND(
            ((total_sales - LAG(total_sales) OVER (PARTITION BY Branch ORDER BY month)) / 
              LAG(total_sales) OVER (PARTITION BY Branch ORDER BY month)) * 100, 2
        ) AS growth_percentage
    FROM monthly_sales
)
SELECT 
    Branch,
    ROUND(AVG(growth_percentage), 2) AS avg_growth_rate
FROM growth_rate
WHERE growth_percentage IS NOT NULL
GROUP BY Branch
ORDER BY avg_growth_rate DESC
LIMIT 1;

-- * Task 2 Most Profitable Product Line for Each Branch


-- Task 2.1: Total Profit per Product Line per Branch
SELECT 
    Branch,
    Productline,
    round(SUM(gross_income),2) AS total_profit
FROM Walmartsales
GROUP BY Branch, Productline
ORDER BY Branch, total_profit DESC;

-- Task 2.2: Most Profitable Product Line per Branch

WITH profit_margin_calc AS (
    SELECT
        Branch,
        Productline,
        SUM(Total - cogs) AS total_profit,
        ROUND(AVG((Total - cogs) / Total) * 100, 2) AS avg_profit_margin
    FROM Walmartsales
    GROUP BY Branch, Productline
),
profit_rank AS (
    SELECT 
        Branch,
        Productline,
        total_profit,
        avg_profit_margin,
        RANK() OVER (PARTITION BY Branch ORDER BY total_profit DESC) AS rnk
    FROM profit_margin_calc
)
SELECT 
    Branch,
    Productline,
    total_profit,
    avg_profit_margin
FROM profit_rank
WHERE rnk = 1
ORDER BY Branch;


-- * Task 3 Customer Segmentation 

-- Task 3.1: Total Spending per Customer

SELECT 
    Customer_ID,
    Customer_type,
    ROUND(SUM(Total), 2) AS total_spending
FROM Walmartsales
GROUP BY Customer_ID, Customer_type
ORDER BY total_spending DESC;


-- Task 3.2: Customer Segmentation Based on Spending
WITH customer_spending AS (
    SELECT 
        Customer_ID,
        Customer_type,
        ROUND(SUM(Total), 2) AS total_spending
    FROM Walmartsales
    GROUP BY Customer_ID, Customer_type
)
SELECT 
    Customer_ID,
    Customer_type,
    total_spending,
    CASE
        WHEN total_spending > 12000 THEN 'High Spender'
        WHEN total_spending BETWEEN 10000 AND 12000 THEN 'Medium Spender'
        ELSE 'Low Spender'
    END AS spending_category
FROM customer_spending
ORDER BY total_spending DESC;

-- * Task 4: Detecting Anomalies in Sales Transactions

-- Task 4.1: Average Sales per Product Line
SELECT 
    Productline,
    ROUND(AVG(Total), 2) AS avg_sales
FROM Walmartsales
GROUP BY Productline;

-- Task 4.2: Detect Anomalies in Sales Transactions

WITH product_stats AS (
    SELECT 
        Productline,
        AVG(Total) AS avg_sales,
        STDDEV(Total) AS std_sales
    FROM Walmartsales
    GROUP BY Productline
)
SELECT 
    w.Invoice_ID,
    w.Productline,
    ROUND(w.Total, 2) AS transaction_total,
    ROUND(p.avg_sales, 2) AS avg_sales,
    ROUND(p.std_sales, 2) AS std_dev,
    ROUND(((w.Total - p.avg_sales) / p.std_sales), 2) AS z_score,
    CASE
        WHEN w.Total > p.avg_sales + (1 * p.std_sales) THEN 'High Anomaly'
        WHEN w.Total < p.avg_sales - (1 * p.std_sales) THEN 'Low Anomaly'
        ELSE 'Normal'
    END AS anomaly_flag
FROM Walmartsales w
JOIN product_stats p 
      ON w.Productline = p.Productline
WHERE (w.Total > p.avg_sales + (1 * p.std_sales)) 
   OR (w.Total < p.avg_sales - (1 * p.std_sales))
ORDER BY anomaly_flag, transaction_total;


-- * Task 5 Most Popular Payment Method by City

-- Task 5.1: Count transactions per payment method per city
SELECT 
    City,
    Payment,
    COUNT(*) AS transaction_count
FROM Walmartsales
GROUP BY City, Payment
ORDER BY City, transaction_count DESC;

-- Task 5.2: Most Popular Payment Method by City
WITH payment_rank AS (
    SELECT 
        City,
        Payment,
        COUNT(*) AS transaction_count,
        RANK() OVER (PARTITION BY City ORDER BY COUNT(*) DESC) AS rnk
    FROM Walmartsales
    GROUP BY City, Payment
)
SELECT 
    City,
    Payment AS most_popular_payment,
    transaction_count
FROM payment_rank
WHERE rnk = 1
ORDER BY City;



-- Task * 6 Monthly Sales Distribution by Gender


SELECT 
    DATE_FORMAT(STR_TO_DATE(Date, '%d-%m-%Y'), '%M') AS month_name,
    Gender,
    ROUND(SUM(Total), 2) AS total_sales
FROM Walmartsales
GROUP BY month_name, Gender, MONTH(STR_TO_DATE(Date, '%d-%m-%Y'))
ORDER BY MONTH(STR_TO_DATE(Date, '%d-%m-%Y')), Gender;



-- * Task 7. Best Product Line by Customer Type


WITH product_rank AS (
    SELECT 
        Customer_type,
        Productline,
        SUM(Quantity) AS total_quantity_sold,
        RANK() OVER (PARTITION BY Customer_type ORDER BY SUM(Quantity) DESC) AS rnk
    FROM Walmartsales
    GROUP BY Customer_type, Productline
)
SELECT 
    Customer_type,
    Productline AS best_product_line,
    total_quantity_sold
FROM product_rank
WHERE rnk = 1
ORDER BY Customer_type;

-- * Task 8. Identifying Repeat Customers 

WITH sales_data AS (
    SELECT 
        Customer_ID,
        STR_TO_DATE(Date, '%d-%m-%Y') AS purchase_date
    FROM Walmartsales
),
date_bounds AS (
    SELECT MIN(STR_TO_DATE(Date, '%d-%m-%Y')) AS start_date
    FROM Walmartsales
)
SELECT 
    s.Customer_ID,
    COUNT(*) AS purchases_in_first_30_days
FROM sales_data s
JOIN date_bounds b
    ON s.purchase_date BETWEEN b.start_date AND DATE_ADD(b.start_date, INTERVAL 30 DAY)
GROUP BY s.Customer_ID
ORDER BY purchases_in_first_30_days DESC;




-- * Task 9. Top 5 Customers by Sales Volume

SELECT 
    Customer_ID,
    ROUND(SUM(Total), 0) AS total_sales
FROM Walmartsales
GROUP BY Customer_ID
ORDER BY total_sales DESC
LIMIT 5;


-- * Task 10. Sales Trends by Day of the Week


SELECT 
    DAYNAME(STR_TO_DATE(Date, '%d-%m-%Y')) AS day_of_week,
    ROUND(SUM(Total), 0) AS total_sales
FROM Walmartsales
GROUP BY day_of_week
ORDER BY FIELD(day_of_week, 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday');




