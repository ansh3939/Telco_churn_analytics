-- Base numbers for Intervention 1 (Contract Upgrade)
SELECT COUNT(*) AS m2m_customers,
ROUND(AVG(monthly_charges),2) AS avg_monthly,
ROUND(AVG(churned)*100,2) AS m2m_churn_rate
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE dc.contract_type = 'Month-to-month';

-- Base numbers for Intervention 2 (Auto-Pay Migration)
SELECT COUNT(*) AS echeck_m2m,
ROUND(AVG(f.churned)*100,2) AS churn_rate
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_payment dp ON f.payment_key = dp.payment_key
WHERE dc.contract_type='Month-to-month' AND dp.payment_method='Electronic check';

-- Fiber + Month-to-month + NO Tech Support (early stage)
SELECT 
COUNT(*) AS customers,
ROUND(AVG(f.churned),4) AS churn_rate_no_ts,
ROUND(AVG(f.monthly_charges),2) AS avg_monthly
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE di.internet_type = 'Fiber optic'
AND dc.contract_type = 'Month-to-month'
AND f.tech_support = 0
AND f.tenure_months <= 6;

-- Same segment but WITH tech support
SELECT 
ROUND(AVG(f.churned),4) AS churn_rate_with_ts
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE di.internet_type = 'Fiber optic'
AND dc.contract_type = 'Month-to-month'
AND f.tech_support = 1;

-- Verify counts in both groups
SELECT 
f.tech_support,
COUNT(*) AS customers,
ROUND(AVG(f.churned)*100,2) AS churn_rate
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE di.internet_type = 'Fiber optic'
AND dc.contract_type = 'Month-to-month'
GROUP BY f.tech_support;

-- -- Onboarding Concierge
SELECT 
COUNT(*) AS customers,
ROUND(AVG(f.churned),4) AS churn_rate,
ROUND(AVG(f.monthly_charges),2) AS avg_monthly
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE di.internet_type = 'Fiber optic'
AND dc.contract_type = 'Month-to-month'
AND f.tenure_months <= 6;

-- Customers with higher engagement (proxy for concierge effect)
SELECT 
ROUND(AVG(f.churned),4) AS churn_after_onboarding
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE di.internet_type = 'Fiber optic'
AND dc.contract_type = 'Month-to-month'
AND f.tenure_months <= 6
AND f.service_adoption_score >= 3;

-- -- Service Adoption Nudge
SELECT 
COUNT(*) AS customers,
ROUND(AVG(f.churned),4) AS churn_rate,
ROUND(AVG(f.monthly_charges),2) AS avg_monthly
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE di.internet_type != 'No'
AND f.service_adoption_score = 0;

-- After Nudge
SELECT 
ROUND(AVG(f.churned),4) AS churn_after_adoption
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE di.internet_type != 'No'
AND f.service_adoption_score >= 1;