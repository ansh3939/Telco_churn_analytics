CREATE TABLE fact_customer_churn (
    customer_key VARCHAR(20) PRIMARY KEY,
    
    contract_key INT,
    internet_key INT,
    payment_key INT,

    -- Measures
    tenure_months INT,
    monthly_charges DECIMAL(8,2),
    total_charges DECIMAL(10,2),

    -- Service flags (from cleaned columns)
    online_security TINYINT,
    online_backup TINYINT,
    device_protection TINYINT,
    tech_support TINYINT,
    streaming_tv TINYINT,
    streaming_movies TINYINT,

    paperless_billing TINYINT,

    -- Additional useful feature
    is_new_customer TINYINT,

    -- Target
    churned TINYINT,

    FOREIGN KEY (contract_key) REFERENCES dim_contract(contract_key),
    FOREIGN KEY (internet_key) REFERENCES dim_internet(internet_key),
    FOREIGN KEY (payment_key) REFERENCES dim_payment(payment_key)
);

INSERT INTO fact_customer_churn
SELECT
c.customer_id,

dc.contract_key,
di.internet_key,
dp.payment_key,

c.tenure,
c.Monthly_Charges,
c.Total_Charges,

    -- USE CLEANED FLAGS
c.OnlineSecurity_flag,
c.OnlineBackup_flag,
c.DeviceProtection_flag,
c.TechSupport_flag,
c.StreamingTV_flag,
c.StreamingMovies_flag,

CASE WHEN c.Paperless_Billing = 'Yes' THEN 1 ELSE 0 END,

c.is_new_customer,

CASE WHEN c.Churn = 'Yes' THEN 1 ELSE 0 END
FROM telco_churn_raw c
JOIN dim_contract dc 
ON dc.contract_type = c.Contract

JOIN dim_internet di 
ON di.internet_type = c.Internet_Service

JOIN dim_payment dp 
ON dp.payment_method = c.Payment_Method;
    
select * from fact_customer_churn;