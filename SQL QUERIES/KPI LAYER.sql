-- -- KPI 1 -- Overall Churn Rate
SELECT
COUNT(*) AS total_customers,
SUM(churned) AS churned_count,
ROUND(SUM(churned)*100.0/COUNT(*), 2) AS churn_rate_pct
FROM fact_customer_churn;

-- -- KPI 2 -- Revenue Churn Rate (MRR Churn)
SELECT
ROUND(SUM(CASE WHEN churned=1 THEN monthly_charges ELSE 0 END), 2) AS lost_mrr,
ROUND(SUM(monthly_charges), 2) AS total_mrr,
ROUND(SUM(CASE WHEN churned=1 THEN monthly_charges ELSE 0 END) * 100.0/SUM(monthly_charges), 2) AS mrr_churn_pct
FROM fact_customer_churn;

-- -- KPI 3 -- Retention Rate by Contract Type
SELECT
dc.contract_type,
COUNT(*) AS total,
SUM(CASE WHEN churned=0 THEN 1 ELSE 0 END) AS retained,
ROUND(SUM(CASE WHEN churned=0 THEN 1 ELSE 0 END)*100.0/COUNT(*),2) AS retention_rate
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
GROUP BY dc.contract_type
ORDER BY retention_rate DESC;


-- -- KPI 4 -- ARPU (Average Revenue Per User)
SELECT
ROUND(AVG(monthly_charges), 2) AS overall_arpu,
ROUND(AVG(CASE WHEN churned=0 THEN monthly_charges END), 2) AS arpu_retained,
ROUND(AVG(CASE WHEN churned=1 THEN monthly_charges END), 2) AS arpu_churned
FROM fact_customer_churn;

-- -- KPI 5 -- Survival-Weighted CLV by Contract
SELECT
dc.contract_type,
ROUND(AVG(f.clv_survival_weighted), 2) AS avg_clv,
ROUND(SUM(f.clv_survival_weighted), 2) AS total_clv,
COUNT(*) AS customers
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE f.churned = 0
GROUP BY dc.contract_type ORDER BY avg_clv DESC;

-- -- KPI 6 -- Annual Revenue Leakage
SELECT
ROUND(SUM(CASE WHEN churned=1 THEN monthly_charges ELSE 0 END), 2) AS monthly_leakage,
ROUND(SUM(CASE WHEN churned=1 THEN monthly_charges ELSE 0 END)*12, 2) AS annual_leakage
FROM fact_customer_churn;

-- -- KPI 7 -- Early Churn Rate (0-12 months)
SELECT
COUNT(*) AS early_customers,
SUM(churned) AS early_churned,
ROUND(SUM(churned)*100.0/COUNT(*), 2) AS early_churn_rate
FROM fact_customer_churn
WHERE tenure_months <= 12;

-- -- KPI 8 -- Service Stickiness Rate
-- Among internet customers only (exclude online_security = -1)
SELECT
COUNT(*) AS internet_customers,
SUM(CASE WHEN service_adoption_score >= 3 THEN 1 ELSE 0 END) AS sticky_count,
ROUND(SUM(CASE WHEN service_adoption_score >= 3 THEN 1 ELSE 0 END) * 100.0/COUNT(*), 2) AS stickiness_rate
FROM fact_customer_churn
WHERE online_security != -1;