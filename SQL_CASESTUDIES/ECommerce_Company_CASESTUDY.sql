CREATE DATABASE  ECommerce_Company;

-- Problem Statement:
-- Identify the top 3 cities with the highest number of customers

SELECT location, COUNT(customer_id) AS number_of_customers
FROM Customers
GROUP BY location
ORDER BY number_of_customers DESC
LIMIT 3;

-- Insight:
-- Delhi, Chennai, and Jaipur have the highest customer concentration.
-- These cities represent core markets and should be prioritized for marketing spend and logistics optimization.

-- Problem Statement:
-- Analyze customer distribution based on number of orders placed

SELECT numberoforders, COUNT(customer_id) AS customercount
FROM (
    SELECT customer_id, COUNT(order_id) AS numberoforders
    FROM Orders
    GROUP BY customer_id
) t
GROUP BY numberoforders
ORDER BY numberoforders ASC;

-- Insight:
-- Customer count decreases as order frequency increases, indicating a funnel drop-off.
-- Majority of customers are low-frequency buyers, showing weak retention and limited repeat behavior.

-- Problem Statement:
-- Identify products with avg quantity = 2 and high revenue

SELECT product_id, AVG(quantity) AS avgquantity,
       SUM(price_per_unit * quantity) AS totalrevenue
FROM OrderDetails
GROUP BY product_id
HAVING AVG(quantity) = 2
ORDER BY totalrevenue DESC;

-- Insight:
-- Certain products generate high revenue despite moderate purchase quantity (avg = 2),
-- indicating higher unit pricing or premium positioning rather than bulk sales.

-- Problem Statement:
-- Count unique customers per product category

SELECT p.category, COUNT(DISTINCT o.customer_id) AS unique_customers
FROM Products p
JOIN OrderDetails od ON p.product_id = od.product_id
JOIN Orders o ON od.order_id = o.order_id
GROUP BY p.category
ORDER BY unique_customers DESC;

-- Insight:
-- Electronics has the highest customer reach, indicating strong market demand.
-- However, high reach ≠ high profitability (needs margin validation).

-- Problem Statement:
-- Month-on-month % change in sales

WITH monthly_sales AS (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS Month,
           SUM(total_amount) AS TotalSales
    FROM Orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
)
SELECT Month, TotalSales,
       ROUND(
           (TotalSales - LAG(TotalSales) OVER (ORDER BY Month)) * 100.0 /
           LAG(TotalSales) OVER (ORDER BY Month), 2
       ) AS PercentChange
FROM monthly_sales;

-- Insight:
-- February 2024 shows the steepest decline, indicating possible demand shock or seasonality.
-- Sales from March–August show volatility with no stable growth trend, suggesting inconsistent demand.

-- Problem Statement:
-- Analyze change in average order value

SELECT Month, AvgOrderValue,
       ROUND(AvgOrderValue - LAG(AvgOrderValue) OVER (ORDER BY Month), 2) AS ChangeInValue
FROM (
    SELECT DATE_FORMAT(order_date, '%Y-%m') AS Month,
           ROUND(AVG(total_amount), 2) AS AvgOrderValue
    FROM Orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
) t;

-- Insight:
-- December shows the highest increase in AOV, indicating higher per-order spending,
-- possibly due to seasonal demand or bundled purchases.

-- Problem Statement:
-- Identify top-selling products by frequency

SELECT product_id, COUNT(order_id) AS salesfrequency
FROM OrderDetails
GROUP BY product_id
ORDER BY salesfrequency DESC
LIMIT 5;

-- Insight:
-- Product 7 has the highest turnover, indicating strong demand and need for frequent restocking.

-- Problem Statement:
-- Identify low-penetration products (<40% customer base)

SELECT *
FROM (
    SELECT p.product_id, p.name,
           COUNT(DISTINCT c.customer_id) AS uniquecustomercount
    FROM Products p
    JOIN OrderDetails od ON p.product_id = od.product_id
    JOIN Orders o ON od.order_id = o.order_id
    JOIN Customers c ON o.customer_id = c.customer_id
    GROUP BY p.product_id, p.name
) t
WHERE uniquecustomercount < (
    SELECT 0.4 * COUNT(DISTINCT customer_id) FROM Customers
);

-- Insight:
-- Certain products have low customer penetration (<40%), indicating limited adoption.
-- This may result from poor visibility, niche demand, or weak positioning—not necessarily demand failure.

-- Problem Statement:
-- Customer acquisition trend

SELECT DATE_FORMAT(first_purchase_date, '%Y-%m') AS FirstPurchaseMonth,
       COUNT(*) AS TotalNewCustomers
FROM (
    SELECT customer_id, MIN(order_date) AS first_purchase_date
    FROM Orders
    GROUP BY customer_id
) t
GROUP BY DATE_FORMAT(first_purchase_date, '%Y-%m');

-- Insight:
-- Customer acquisition shows a declining trend, indicating weakening inflow of new users.
-- Suggests reduced marketing effectiveness or market saturation.

-- Problem Statement:
-- Identify peak sales months

SELECT DATE_FORMAT(order_date, '%Y-%m') AS Month,
       SUM(total_amount) AS TotalSales
FROM Orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY TotalSales DESC
LIMIT 3;

-- Insight:
-- September and December are peak sales months, requiring advance inventory planning and resource allocation.

-- Problem Statement:
-- Segment customers based on Recency, Frequency, and Monetary value

WITH rfm AS (
    SELECT 
        customer_id,
        DATEDIFF(CURDATE(), MAX(order_date)) AS recency,
        COUNT(order_id) AS frequency,
        SUM(total_amount) AS monetary
    FROM Orders
    GROUP BY customer_id
),
rfm_scores AS (
    SELECT *,
        NTILE(3) OVER (ORDER BY recency DESC) AS r_score,
        NTILE(3) OVER (ORDER BY frequency) AS f_score,
        NTILE(3) OVER (ORDER BY monetary) AS m_score
    FROM rfm
)
SELECT *,
       (r_score + f_score + m_score) AS rfm_score
FROM rfm_scores;

-- Insight:
-- Customers with high frequency and monetary scores contribute disproportionately to revenue,
-- while a large segment of customers fall into low-frequency, low-value categories.
-- Indicates strong dependence on a small high-value customer base and weak overall retention.


-- Problem Statement:
-- Analyze customer retention by cohort (based on first purchase month)

WITH cohort AS (
    SELECT 
        customer_id,
        DATE_FORMAT(MIN(order_date), '%Y-%m') AS cohort_month
    FROM Orders
    GROUP BY customer_id
),
activity AS (
    SELECT 
        o.customer_id,
        DATE_FORMAT(o.order_date, '%Y-%m') AS activity_month
    FROM Orders o
)
SELECT 
    c.cohort_month,
    a.activity_month,
    COUNT(DISTINCT a.customer_id) AS active_customers
FROM cohort c
JOIN activity a 
    ON c.customer_id = a.customer_id
GROUP BY c.cohort_month, a.activity_month
ORDER BY c.cohort_month, a.activity_month;
-- Insight:
-- Customer retention declines significantly after the initial purchase month,
-- indicating poor repeat engagement.
-- Majority of cohorts show rapid drop-off, highlighting a retention gap in the business model.

-- Problem Statement:
-- Identify contribution of top customers to total revenue (Pareto principle)

WITH customer_revenue AS (
    SELECT 
        customer_id,
        SUM(total_amount) AS revenue
    FROM Orders
    GROUP BY customer_id
),
ranked AS (
    SELECT *,
        SUM(revenue) OVER (ORDER BY revenue DESC) AS cumulative_revenue,
        SUM(revenue) OVER () AS total_revenue
    FROM customer_revenue
)
SELECT *,
       ROUND((cumulative_revenue / total_revenue) * 100, 2) AS cumulative_percent
FROM ranked
ORDER BY revenue DESC;
-- Insight:
-- A small percentage of customers contribute a disproportionately large share of total revenue,
-- confirming Pareto distribution (80/20 behavior).
-- Business is highly dependent on top customers, increasing risk if high-value users churn.