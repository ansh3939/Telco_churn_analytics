-- -- Creating the Dimension Tables

-- dim_contract
CREATE TABLE dim_contract (
contract_key INT PRIMARY KEY AUTO_INCREMENT,
contract_type VARCHAR(20) NOT NULL,
is_long_term TINYINT, -- 0 = Month-to-month, 1 = annual or 2-year
commitment_months INT -- 0, 12, or 24
);
INSERT INTO dim_contract (contract_type, is_long_term, commitment_months) VALUES
('Month-to-month', 0, 0),
('One year', 1, 12),
('Two year', 1, 24);
-- Verify
SELECT * FROM dim_contract;

-- dim_internet 
CREATE TABLE dim_internet (
internet_key INT PRIMARY KEY AUTO_INCREMENT,
internet_type VARCHAR(15) NOT NULL,
has_internet TINYINT, -- 1 if DSL or Fiber, 0 if No
is_fiber TINYINT -- 1 if Fiber optic, else 0
);
INSERT INTO dim_internet (internet_type, has_internet, is_fiber) VALUES
('DSL', 1, 0),
('Fiber optic', 1, 1),
('No', 0, 0);
SELECT * FROM dim_internet;


-- dim_payments
CREATE TABLE dim_payment (
payment_key INT PRIMARY KEY AUTO_INCREMENT,
payment_method VARCHAR(35) NOT NULL,
is_auto_pay TINYINT -- 1 for automatic payment methods
);
INSERT INTO dim_payment (payment_method, is_auto_pay) VALUES
('Bank transfer (automatic)', 1),
('Credit card (automatic)', 1),
('Electronic check', 0),
('Mailed check', 0);


-- dim_customers
CREATE TABLE dim_customer (
customer_key VARCHAR(20) PRIMARY KEY,
gender VARCHAR(10),
is_senior TINYINT,
has_partner TINYINT,
has_dependents TINYINT
);
INSERT INTO dim_customer
SELECT
customer_id,
gender,
Senior_Citizen AS is_senior,
CASE WHEN Partner='Yes' THEN 1 ELSE 0 END,
CASE WHEN Dependents='Yes' THEN 1 ELSE 0 END
FROM telco_churn_raw;
SELECT * FROM dim_customer;



-- -- Create the Fact Table
CREATE TABLE fact_customer_churn (
customer_key VARCHAR(20) PRIMARY KEY,
contract_key INT,
internet_key INT,
payment_key INT,
-- Measures
tenure_months INT,
monthly_charges DECIMAL(8,2),
total_charges DECIMAL(10,2),
-- Service flags: 1=Yes, 0=No, -1=No internet (not applicable)
online_security TINYINT,
online_backup TINYINT,
device_protection TINYINT,
tech_support TINYINT,
streaming_tv TINYINT,
streaming_movies TINYINT,
paperless_billing TINYINT,
-- Target variable
churned TINYINT,
FOREIGN KEY (contract_key) REFERENCES dim_contract(contract_key),
FOREIGN KEY (internet_key) REFERENCES dim_internet(internet_key),
FOREIGN KEY (payment_key) REFERENCES dim_payment(payment_key)
);

select * from telco_churn_raw;


INSERT INTO fact_customer_churn
SELECT
c.customer_id,
dc.contract_key,
di.internet_key,
dp.payment_key,
c.tenure,
c.Monthly_Charges,
NULLIF(TRIM(c.Total_Charges),''), -- blank string becomes NULL; fixed in Phase 3
CASE c.Online_Security WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE c.Online_Backup WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE c.Device_Protection WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE c.Tech_Support WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE c.Streaming_TV WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE c.Streaming_Movies WHEN 'Yes' THEN 1 WHEN 'No' THEN 0 ELSE -1 END,
CASE WHEN c.Paperless_Billing='Yes' THEN 1 ELSE 0 END,
CASE WHEN c.Churn='Yes' THEN 1 ELSE 0 END
FROM telco_churn_raw c
JOIN dim_contract dc ON dc.contract_type = c.Contract
JOIN dim_internet di ON di.internet_type = c.Internet_Service
JOIN dim_payment dp ON dp.payment_method = c.Payment_Method;


-- -- Validate the Star Schema
-- Check 1: row count must match source
SELECT COUNT(*) FROM fact_customer_churn;

-- Check 2: churn total must match source
SELECT SUM(churned) FROM fact_customer_churn;

-- Check 3: no NULL charges for customers who have tenure > 0
SELECT COUNT(*) FROM fact_customer_churn
WHERE total_charges IS NULL AND tenure_months > 0;

-- Check 4: no orphaned foreign keys
SELECT COUNT(*) FROM fact_customer_churn f
LEFT JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE dc.contract_key IS NULL;


-- -- Step 6: Indexes, EXPLAIN and partitioning
CREATE INDEX idx_fact_contract ON fact_customer_churn (contract_key);
CREATE INDEX idx_fact_internet ON fact_customer_churn (internet_key);
CREATE INDEX idx_fact_payment ON fact_customer_churn (payment_key);
CREATE INDEX idx_fact_churned ON fact_customer_churn (churned);
CREATE INDEX idx_fact_contract_churn
ON fact_customer_churn (contract_key, churned);
-- Inspect whether MySQL uses the index
EXPLAIN FORMAT=TREE
SELECT COUNT(*) FROM fact_customer_churn
WHERE contract_key = 1 AND churned = 1;
-- Look for 'Index range scan' on idx_fact_contract_churn (good)
-- vs 'Table scan' on fact_customer_churn (bad at large n)