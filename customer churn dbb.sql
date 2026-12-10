USE ecomm;
SET SQL_SAFE_UPDATES = 0;

-- 1. DATA CLEANING

-- Mean imputation
SET @m1 = (SELECT ROUND(AVG(WarehouseToHome)) FROM customer_churn);
SET @m2 = (SELECT ROUND(AVG(HourSpendOnApp)) FROM customer_churn);
SET @m3 = (SELECT ROUND(AVG(OrderAmountHikeFromlastYear)) FROM customer_churn);
SET @m4 = (SELECT ROUND(AVG(DaySinceLastOrder)) FROM customer_churn);

UPDATE customer_churn SET WarehouseToHome = @m1 WHERE WarehouseToHome IS NULL;
UPDATE customer_churn SET HourSpendOnApp = @m2 WHERE HourSpendOnApp IS NULL;
UPDATE customer_churn SET OrderAmountHikeFromlastYear = @m3 WHERE OrderAmountHikeFromlastYear IS NULL;
UPDATE customer_churn SET DaySinceLastOrder = @m4 WHERE DaySinceLastOrder IS NULL;

-- Mode imputation
SET @mo1 = (SELECT Tenure FROM customer_churn WHERE Tenure IS NOT NULL GROUP BY Tenure ORDER BY COUNT(*) DESC LIMIT 1);
SET @mo2 = (SELECT CouponUsed FROM customer_churn WHERE CouponUsed IS NOT NULL GROUP BY CouponUsed ORDER BY COUNT(*) DESC LIMIT 1);
SET @mo3 = (SELECT OrderCount FROM customer_churn WHERE OrderCount IS NOT NULL GROUP BY OrderCount ORDER BY COUNT(*) DESC LIMIT 1);

UPDATE customer_churn SET Tenure = @mo1 WHERE Tenure IS NULL;
UPDATE customer_churn SET CouponUsed = @mo2 WHERE CouponUsed IS NULL;
UPDATE customer_churn SET OrderCount = @mo3 WHERE OrderCount IS NULL;

-- Outlier removal
DELETE FROM customer_churn WHERE WarehouseToHome > 100;

-- Inconsistency correction
UPDATE customer_churn SET PreferredLoginDevice = 'Mobile Phone' WHERE PreferredLoginDevice = 'Phone';
UPDATE customer_churn SET PreferredPaymentMode = 'Cash on Delivery' WHERE PreferredPaymentMode = 'COD';
UPDATE customer_churn SET PreferredPaymentMode = 'Credit Card' WHERE PreferredPaymentMode = 'CC';

-- 2. DATA TRANSFORMATION

ALTER TABLE customer_churn RENAME COLUMN PreferedOrderCat TO PreferredOrderCat;
ALTER TABLE customer_churn RENAME COLUMN HourSpendOnApp TO HoursSpentOnApp;

ALTER TABLE customer_churn ADD COLUMN ComplaintReceived VARCHAR(5);
UPDATE customer_churn SET ComplaintReceived = IF(Complain = 1, 'Yes', 'No');

ALTER TABLE customer_churn ADD COLUMN ChurnStatus VARCHAR(10);
UPDATE customer_churn SET ChurnStatus = IF(Churn = 1, 'Churned', 'Active');

ALTER TABLE customer_churn DROP COLUMN Churn, DROP COLUMN Complain;


USE ecomm;

SELECT COUNT(*) AS Total_Rows
FROM customer_churn;

SELECT
    SUM(WarehouseToHome IS NULL) AS Missing_Warehouse,
    SUM(HoursSpentOnApp IS NULL) AS Missing_Hours,
    SUM(Tenure IS NULL) AS Missing_Tenure,
    SUM(CouponUsed IS NULL) AS Missing_Coupon,
    SUM(OrderCount IS NULL) AS Missing_OrderCount
FROM customer_churn;

SELECT * FROM customer_churn LIMIT 10;

USE ecomm;

-- Q1: Churned and active count
SELECT ChurnStatus, COUNT(*) AS customers
FROM customer_churn
GROUP BY ChurnStatus;

-- Q2: Average tenure and total cashback of churned customers
SELECT AVG(Tenure) AS avg_tenure, SUM(CashbackAmount) AS total_cashback
FROM customer_churn
WHERE ChurnStatus = 'Churned';

-- Q3: Percentage of churned customers who complained
SELECT ROUND(SUM(ComplaintReceived = 'Yes') * 100 / COUNT(*), 2) AS pct_complained
FROM customer_churn
WHERE ChurnStatus = 'Churned';

-- Q4: City tier with most churned customers preferring Laptop & Accessory
SELECT CityTier, COUNT(*) AS churned_count
FROM customer_churn
WHERE ChurnStatus = 'Churned' AND PreferredOrderCat = 'Laptop & Accessory'
GROUP BY CityTier
ORDER BY churned_count DESC
LIMIT 1;

-- Q5: Most preferred payment mode among active customers
SELECT PreferredPaymentMode, COUNT(*) AS cnt
FROM customer_churn
WHERE ChurnStatus = 'Active'
GROUP BY PreferredPaymentMode
ORDER BY cnt DESC
LIMIT 1;

-- Q6: Total order amount hike, single customers who prefer mobile phones
SELECT SUM(OrderAmountHikeFromlastYear) AS total_hike
FROM customer_churn
WHERE MaritalStatus = 'Single' AND PreferredOrderCat = 'Mobile Phone';

-- Q7: Average devices registered, UPI users
SELECT AVG(NumberOfDeviceRegistered) AS avg_devices
FROM customer_churn
WHERE PreferredPaymentMode = 'UPI';

-- Q8: City tier with highest number of customers
SELECT CityTier, COUNT(*) AS customers
FROM customer_churn
GROUP BY CityTier
ORDER BY customers DESC
LIMIT 1;

-- Q9: Gender that used the highest number of coupons
SELECT Gender, SUM(CouponUsed) AS total_coupons
FROM customer_churn
GROUP BY Gender
ORDER BY total_coupons DESC
LIMIT 1;

-- Q10: Number of customers and max hours on app, per category
SELECT PreferredOrderCat, COUNT(*) AS customers, MAX(HoursSpentOnApp) AS max_hours
FROM customer_churn
GROUP BY PreferredOrderCat;

-- Q11: Total order count, credit card users with max satisfaction score
SELECT SUM(OrderCount) AS total_orders
FROM customer_churn
WHERE PreferredPaymentMode = 'Credit Card'
  AND SatisfactionScore = (SELECT MAX(SatisfactionScore) FROM customer_churn);

-- Q12: Average satisfaction score of customers who complained
SELECT AVG(SatisfactionScore) AS avg_satisfaction
FROM customer_churn
WHERE ComplaintReceived = 'Yes';

-- Q13: Preferred order categories among customers who used more than 5 coupons
SELECT DISTINCT PreferredOrderCat
FROM customer_churn
WHERE CouponUsed > 5;

-- Q14: Top 3 categories by average cashback
SELECT PreferredOrderCat, AVG(CashbackAmount) AS avg_cashback
FROM customer_churn
GROUP BY PreferredOrderCat
ORDER BY avg_cashback DESC
LIMIT 3;

-- Q15: Payment modes with average tenure 10 months and more than 500 orders
SELECT PreferredPaymentMode
FROM customer_churn
GROUP BY PreferredPaymentMode
HAVING AVG(Tenure) = 10 AND SUM(OrderCount) > 500;

-- Q16: Distance category and churn status breakdown
SELECT
  CASE
    WHEN WarehouseToHome <= 5  THEN 'Very Close Distance'
    WHEN WarehouseToHome <= 10 THEN 'Close Distance'
    WHEN WarehouseToHome <= 15 THEN 'Moderate Distance'
    ELSE 'Far Distance'
  END AS distance_category,
  ChurnStatus,
  COUNT(*) AS customers
FROM customer_churn
GROUP BY distance_category, ChurnStatus
ORDER BY distance_category, ChurnStatus;

-- Q17: Married, City Tier 1, order count above overall average
SELECT *
FROM customer_churn
WHERE MaritalStatus = 'Married'
  AND CityTier = 1
  AND OrderCount > (SELECT AVG(OrderCount) FROM customer_churn);
