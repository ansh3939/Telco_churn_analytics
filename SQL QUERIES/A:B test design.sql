-- -- Test 1 (Auto-Pay Migration)
use telco_db;

SELECT f.customer_key, f.monthly_charges, f.tenure_months
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_payment dp ON f.payment_key = dp.payment_key
WHERE dc.contract_type = 'Month-to-month'
AND dp.payment_method = 'Electronic check'
AND f.churned = 0;

-- -- Test 2: Tech Support
SELECT 
f.customer_key,
f.monthly_charges,
f.tenure_months
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE dc.contract_type = 'Month-to-month'
AND di.internet_type = 'Fiber optic'
AND f.churned = 0;

-- -- Test3: Contract Upgrade
SELECT 
    f.customer_key,
    f.monthly_charges,
    f.tenure_months
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE dc.contract_type = 'Month-to-month'
  AND f.churned = 0;
  
-- -- Test 4: Service adoption nudge
SELECT 
f.customer_key,
f.monthly_charges,
f.tenure_months,
f.service_adoption_score
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE di.internet_type != 'No'
AND f.service_adoption_score = 0
AND f.churned = 0;