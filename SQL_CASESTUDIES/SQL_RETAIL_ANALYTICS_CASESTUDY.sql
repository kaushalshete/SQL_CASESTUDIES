CREATE DATABASE SQL_RETAIL_ANALYTICS_CASESTUDY;

/*
Write a query to identify the number of duplicates in "sales_transaction" table. Also, create a separate table containing the unique values and remove 
the the original table from the databases and replace the name of the new table with the original name.
*/
-- Step 1: Identify duplicates per TransactionID
SELECT 
    TransactionID,
    COUNT(*)
FROM sales_transaction
GROUP BY TransactionID
HAVING COUNT(*) > 1;

-- Step 2: Create table with unique rows (FULL ROW DISTINCT)
CREATE TABLE sales_transaction_new AS
SELECT DISTINCT *
FROM sales_transaction;
-- Step 3: Drop original table
DROP TABLE sales_transaction;
-- Step 4: Rename new table
ALTER TABLE sales_transaction_new
RENAME TO sales_transaction;
-- Step 5: Verify
SELECT * FROM sales_transaction;

/*
Write a query to identify the discrepancies in the price of the same product in "sales_transaction" and "product_inventory" tables. 
Also, update those discrepancies to match the price in both the tables.
*/
-- Step 1: Identify discrepancies (FIRST OUTPUT)
SELECT 
    s.transactionid,
    s.price AS transactionPrice,
    p.price AS inventoryPrice
FROM sales_transaction s
JOIN product_inventory p
ON s.productid = p.productid
WHERE s.price <> p.price;
-- Step 2: Update discrepancies
UPDATE sales_transaction st
JOIN product_inventory pi
ON st.productid = pi.productid
SET st.price = pi.price
WHERE st.price <> pi.price;
-- Step 3: Verify (SECOND OUTPUT)
SELECT * from sales_transaction;

/*
Write a SQL query to identify the null values in the dataset and replace those by “Unknown”.
*/

select count(*) from customer_profiles 
where location is null;
update customer_profiles 
set location = "unknown"
where location is null;
select * from customer_profiles;

/*
Write a SQL query to clean the DATE column in the dataset.
*/

alter table Sales_transaction
modify column transactiondate  date;
create table updated_date_col
select * from Sales_transaction;
alter table updated_date_col
add column transactiondate_updated date;
update updated_date_col
set transactiondate_updated = transactiondate;
drop table Sales_transaction;
alter table updated_date_col 
rename to Sales_transaction;
select * from Sales_transaction;


/*
Write a SQL query to clean the DATE column in the dataset.
*/

alter table Sales_transaction
modify column transactiondate  date;
create table updated_date_col
select * from Sales_transaction;
alter table updated_date_col
add column transactiondate_updated date;
update updated_date_col
set transactiondate_updated = transactiondate;
drop table Sales_transaction;
alter table updated_date_col 
rename to Sales_transaction;
select * from Sales_transaction;

/*
Write a SQL query to summarize the total sales and quantities sold per product by the company.
*/

select productid, 
sum(quantitypurchased) as totalunitssold, 
sum(quantitypurchased *price) as totalsales 
from Sales_transaction
group by productid
order by totalsales desc;

/*
Write a SQL query to count the number of transactions per customer to understand purchase frequency.
*/

select customerid, count(transactionid) as numberoftransactions from Sales_transaction
group by customerid
order by numberoftransactions desc;

/*
Write a SQL query to evaluate the performance of the product categories based on the total sales which help us understand the product categories 
which needs to be promoted in the marketing campaigns.
*/

select category, 
sum(quantitypurchased) as totalunitssold, 
sum(quantitypurchased *s.price) as totalsales 
from Sales_transaction s
inner join product_inventory p
on s.productid = p.productid
group by category
order by totalsales desc;

/*
Write a SQL query to find the top 10 products with the highest total sales revenue from the sales transactions. 
This will help the company to identify the High sales products which needs to be focused to increase the revenue of the company.
*/

select productid, sum(quantitypurchased *price) as totalrevenue from Sales_transaction
group by productid
order by totalrevenue desc
limit 10;

/*
Write a SQL query to find the ten products with the least amount of units sold from the sales transactions, 
provided that at least one unit was sold for those products.
*/

select productid, sum(quantitypurchased) as totalunitssold from Sales_transaction
group by productid
having sum(quantitypurchased) > 0
order by totalunitssold asc
limit 10; 

/*
Write a SQL query to identify the sales trend to understand the revenue pattern of the company.
*/

SELECT 
DATE_FORMAT(transactiondate, '%Y-%m-%d') AS datetrans,
COUNT(transactionid) AS transaction_count,
SUM(quantitypurchased) AS totalunitssold,
ROUND(SUM(quantitypurchased * price), 2) AS totalsales
FROM sales_transaction
GROUP BY DATE_FORMAT(transactiondate, '%Y-%m-%d')
ORDER BY datetrans DESC;

/*
Write a SQL query to understand the month on month growth rate of sales of the company which will help understand the growth trend of the company.
*/

SELECT 
    *,
    round(lag(total_sales) OVER (ORDER BY  month),2) AS previous_month_sales,
    round((total_sales - lag(total_sales) OVER (ORDER BY  month)) / lag(total_sales) OVER (ORDER BY  month)*100,2) as mom_growth_percentage
FROM (
    SELECT 
        MONTH(transactiondate) AS month,
        round(SUM(quantitypurchased * price),2) AS total_sales
    FROM sales_transaction
    GROUP BY 
        YEAR(transactiondate), 
        MONTH(transactiondate)
) t;

/*
Write a SQL query that describes the number of transaction along with the total amount spent by each customer 
which are on the higher side and will help us understand the customers who are the high frequency purchase customers in the company.
*/

select 
customerid,
count(transactionid) as numberoftransactions,
sum(quantitypurchased*price) as totalspent
 from sales_transaction
 group by customerid
 having count(transactionid) > 10 and sum(quantitypurchased*price) > 1000
 order by totalspent desc;

/*
Write a SQL query that describes the number of transaction along with the total amount spent by each customer, 
which will help us understand the customers who are occasional customers or have low purchase frequency in the company.
*/

SELECT 
    customerid,
    COUNT(transactionid) AS numberoftransactions,
    SUM(quantitypurchased * price) AS totalspent
FROM Sales_transaction
GROUP BY customerid
HAVING COUNT(transactionid) <= 2
ORDER BY numberoftransactions ASC, totalspent DESC;

/*
Write a SQL query that describes the total number of purchases made by each customer against
 each productID to understand the repeat customers in the company
*/

select customerid, productid, count(transactionid) as timespurchased from Sales_transaction
group by customerid, productid
having count(transactionid) > 1
order by timespurchased desc;

/*
Write a SQL query that describes the duration between the first and the last purchase of the 
customer in that particular company to understand the loyalty of the customer.
*/

select customerid, 
min(transactiondate) as firstpurchase, 
max(transactiondate) as lastpurchase, 
datediff(max(transactiondate), 
min(transactiondate)) as daysbetweenpurchases 
from Sales_transaction
group by customerid
having datediff(max(transactiondate), min(transactiondate)) > 0
order by daysbetweenpurchases desc;

/*
Write an SQL query that segments customers based on the total quantity of products they have purchased. 
Also, count the number of customers in each segment which will help us target a particular segment for marketing.
*/

create table customer_segment 
select 
            c.customerid, 
            case when sum(quantitypurchased) >30 then "High"
                    when sum(quantitypurchased) > 10 then "Med"
                    else "Low"
                end as `customer segment`
from customer_profiles c
inner join sales_transaction s
on c.customerid = s.customerid
group by c.customerid;

select `customer segment` as customersegment, count(*) from customer_segment
group by `customer segment`;