SELECT COUNT(*) AS blank_count
FROM telco_churn_raw
WHERE total_Charges = ' ' OR total_Charges IS NULL;

SELECT customer_ID, tenure, Monthly_Charges, Total_Charges, Churn
FROM telco_churn_raw
WHERE Total_Charges = ' ' OR Total_Charges IS NULL;


-- Step A: replacing blank strings with '0' BEFORE converting data type
SET sql_safe_updates=0;
UPDATE telco_churn_raw
SET Total_Charges = '0'
WHERE Total_Charges = ' ' OR Total_Charges IS NULL;
Set sql_safe_updates=1;
-- Step B:convert VARCHAR to DECIMAL
ALTER TABLE telco_churn_raw MODIFY COLUMN Total_Charges DECIMAL(10,2);
-- Step C: verify no NULLs remain
SELECT COUNT(*) AS remaining_nulls FROM telco_churn_raw WHERE Total_Charges IS NULL;


-- -- Issue2: Senior citizen as INT
ALTER TABLE telco_churn_raw ADD COLUMN Senior_Citizen_label VARCHAR(5);
UPDATE telco_churn_raw
SET Senior_Citizen_label = CASE WHEN Senior_Citizen = 1 THEN 'Yes' ELSE 'No' END;

-- Verify
SELECT 
    Senior_Citizen_label, COUNT(*) AS n
FROM
    telco_churn_raw
GROUP BY Senior_Citizen_label;


-- -- Issue 3 -- Service Column 3-Level Encoding

-- Add 6 flag columns at once
ALTER TABLE telco_churn_raw
ADD COLUMN OnlineSecurity_flag TINYINT,
ADD COLUMN OnlineBackup_flag TINYINT,
ADD COLUMN DeviceProtection_flag TINYINT,
ADD COLUMN TechSupport_flag TINYINT,
ADD COLUMN StreamingTV_flag TINYINT,
ADD COLUMN StreamingMovies_flag TINYINT;

-- Populate all 6 in one UPDATE statement
UPDATE telco_churn_raw SET
OnlineSecurity_flag = CASE Online_Security WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
OnlineBackup_flag = CASE Online_Backup WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
DeviceProtection_flag = CASE Device_Protection WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
TechSupport_flag = CASE Tech_Support WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
StreamingTV_flag = CASE Streaming_TV WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
StreamingMovies_flag = CASE Streaming_Movies WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END;

SELECT OnlineSecurity_flag AS flag, COUNT(*) AS n
FROM telco_churn_raw 
GROUP BY flag;


-- -- Issue 4 - Flag tenure=0 New Customers

ALTER TABLE telco_churn_raw ADD COLUMN is_new_customer TINYINT DEFAULT 0;
UPDATE telco_churn_raw SET is_new_customer = 1 WHERE tenure = 0;
SELECT is_new_customer, COUNT(*) AS n FROM telco_churn_raw GROUP BY is_new_customer;

-- -- Validation 

SELECT 'Total_Charges NULL' AS chk, COUNT(*) AS result
FROM telco_churn_raw
WHERE total_charges IS NULL
UNION ALL
SELECT 'Row count', COUNT(*)
FROM telco_churn_raw
UNION ALL
SELECT 'Churn=Yes count',
       SUM(CASE WHEN churn = 'Yes' THEN 1 ELSE 0 END)
FROM telco_churn_raw
UNION ALL
SELECT 'New customer flags',
       SUM(is_new_customer)
FROM telco_churn_raw
UNION ALL
SELECT 'Senior label values',
       COUNT(DISTINCT senior_citizen_label)
FROM telco_churn_raw;