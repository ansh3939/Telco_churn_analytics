CREATE DATABASE telco_db;
USE telco_db;



CREATE TABLE telco_churn_raw (
    customer_id VARCHAR(50) PRIMARY KEY,
    gender VARCHAR(10),
    senior_citizen INT,
    partner VARCHAR(5),
    dependents VARCHAR(5),
    tenure INT,
    phone_service VARCHAR(5),
    multiple_lines VARCHAR(20),
    internet_service VARCHAR(20),
    online_security VARCHAR(20),
    online_backup VARCHAR(20),
    device_protection VARCHAR(20),
    tech_support VARCHAR(20),
    streaming_tv VARCHAR(20),
    streaming_movies VARCHAR(20),
    contract VARCHAR(20),
    paperless_billing VARCHAR(5),
    payment_method VARCHAR(50),
    monthly_charges DECIMAL(10,2),
    total_charges VARCHAR(20),  -- keeping it as string initially
    churn VARCHAR(5)
);

select * from telco_churn_raw;
describe telco_churn_raw;

-- -- Verify the Grain
SELECT
COUNT(*) AS total_rows,
COUNT(DISTINCT customer_id) AS unique_ids,
COUNT(*) - COUNT(DISTINCT customer_id) AS duplicates
FROM telco_churn_raw;

-- -- Check Cardinality of Every Categorical Column
SELECT 'Contract' AS col, COUNT(DISTINCT Contract) AS vals FROM telco_churn_raw UNION ALL
SELECT 'InternetService', COUNT(DISTINCT Internet_Service) FROM telco_churn_raw UNION ALL
SELECT 'PaymentMethod', COUNT(DISTINCT Payment_Method) FROM telco_churn_raw UNION ALL
SELECT 'gender', COUNT(DISTINCT gender) FROM telco_churn_raw UNION ALL
SELECT 'tenure', COUNT(DISTINCT tenure) FROM telco_churn_raw UNION ALL
SELECT 'MonthlyCharges', COUNT(DISTINCT Monthly_Charges) FROM telco_churn_raw
ORDER BY vals;

-- -- Baseline Churn Rate
SELECT
Churn,
COUNT(*) AS telco_churn_raw,
ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM telco_churn_raw), 2) AS pct
FROM telco_churn_raw
GROUP BY Churn
ORDER BY Churn DESC;

-- Churn=Yes: 1869 customers | 26.54%
-- Churn=No : 5174 customers | 73.46%

