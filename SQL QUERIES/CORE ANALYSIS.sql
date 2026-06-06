-- -- Pillar 1 -- Customer Lifecycle and Churn Dynamics

-- Contract x Revenue Impact
SELECT
dc.contract_type,
COUNT(*) AS total,
SUM(f.churned) AS churned,
ROUND(AVG(f.churned)*100, 2) AS churn_rate,
ROUND(AVG(f.monthly_charges), 2) AS avg_monthly,
ROUND(SUM(CASE WHEN f.churned=1 THEN f.monthly_charges ELSE 0 END),2) AS lost_mrr
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
GROUP BY dc.contract_type
ORDER BY lost_mrr DESC;

-- Which type of month-to-month customers are worst?
SELECT
di.internet_type,
dc.contract_type,
COUNT(*) AS total,
SUM(f.churned) AS churned,
ROUND(AVG(f.churned)*100, 2) AS churn_rate,
ROUND(SUM(CASE WHEN f.churned=1 THEN f.monthly_charges ELSE 0 END),2) AS lost_mrr
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
GROUP BY di.internet_type, dc.contract_type
ORDER BY churn_rate DESC
LIMIT 6;


-- -- Pillar 2 -- Revenue Leakage and Monetization

-- Revenue Loss by Payment Method
SELECT
dp.payment_method,
dp.is_auto_pay,
COUNT(*) AS total,
SUM(f.churned) AS churned,
ROUND(AVG(f.churned)*100, 2) AS churn_rate,
ROUND(SUM(CASE WHEN f.churned=1 THEN f.monthly_charges ELSE 0 END),2) AS lost_mrr
FROM fact_customer_churn f
JOIN dim_payment dp ON f.payment_key = dp.payment_key
GROUP BY dp.payment_method, dp.is_auto_pay
ORDER BY churn_rate DESC;

SELECT
risk_decile,
COUNT(*) AS customers,
SUM(churned) AS churned,
ROUND(AVG(churned)*100, 2) AS churn_rate,
ROUND(SUM(CASE WHEN churned=1 THEN monthly_charges ELSE 0 END),2) AS lost_mrr
FROM (
SELECT *,
NTILE(10) OVER (ORDER BY revenue_risk_score DESC) AS risk_decile
FROM fact_customer_churn
) ranked
GROUP BY risk_decile
ORDER BY risk_decile;


-- high-risk customers (Decile 1) who have NOT churned yet
SELECT *
FROM (
    SELECT 
        f.*,
        NTILE(10) OVER (ORDER BY revenue_risk_score DESC) AS risk_decile
    FROM fact_customer_churn f
) ranked
WHERE risk_decile = 1
  AND churned = 0;
  
-- -- high-risk customers (Decile 2) who have NOT churned yet
SELECT count(*)
FROM (
    SELECT 
        f.*,
        NTILE(10) OVER (ORDER BY revenue_risk_score DESC) AS risk_decile
    FROM fact_customer_churn f
) ranked
WHERE risk_decile = 2
  AND churned = 0;



-- -- Pillar 3 -- Service Quality and Experience Impact

-- Analysis 3.1 -- Retention Lift from Each Add-on Service
SELECT
'TechSupport' AS service,
ROUND(AVG(CASE WHEN tech_support=1 THEN churned*1.0 END)*100,2) AS churn_with,
ROUND(AVG(CASE WHEN tech_support=0 THEN churned*1.0 END)*100,2) AS churn_without,
ROUND(AVG(CASE WHEN tech_support=0 THEN churned*1.0 END)*100
-AVG(CASE WHEN tech_support=1 THEN churned*1.0 END)*100, 2) AS lift_pp
FROM fact_customer_churn WHERE tech_support != -1
UNION ALL
SELECT 'OnlineSecurity',
ROUND(AVG(CASE WHEN online_security=1 THEN churned*1.0 END)*100,2),
ROUND(AVG(CASE WHEN online_security=0 THEN churned*1.0 END)*100,2),
ROUND(AVG(CASE WHEN online_security=0 THEN churned*1.0 END)*100
-AVG(CASE WHEN online_security=1 THEN churned*1.0 END)*100, 2)
FROM fact_customer_churn WHERE online_security != -1
UNION ALL
SELECT 'StreamingTV',
ROUND(AVG(CASE WHEN streaming_tv=1 THEN churned*1.0 END)*100,2),
ROUND(AVG(CASE WHEN streaming_tv=0 THEN churned*1.0 END)*100,2),
ROUND(AVG(CASE WHEN streaming_tv=0 THEN churned*1.0 END)*100
-AVG(CASE WHEN streaming_tv=1 THEN churned*1.0 END)*100, 2)
FROM fact_customer_churn WHERE streaming_tv != -1
ORDER BY lift_pp DESC;

-- Analysis 3.2 -- Why Fiber Churns: The Support Gap
SELECT
di.internet_type,
ROUND(AVG(f.service_adoption_score), 2) AS avg_adoption,
ROUND(AVG(f.monthly_charges), 2) AS avg_monthly,
ROUND(SUM(CASE WHEN f.tech_support=1 THEN 1 ELSE 0 END)*100.0
/SUM(CASE WHEN f.tech_support!=-1 THEN 1 ELSE 0 END), 2) AS techsupport_pct,
ROUND(AVG(f.churned)*100, 2) AS churn_rate
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE di.internet_type != 'No'
GROUP BY di.internet_type;

-- Fiber customers in top risk deciles with low service adoption
SELECT 
f.customer_key,
f.monthly_charges,
f.service_adoption_score,
f.revenue_risk_score,
dc.contract_type,
dp.payment_method
FROM (
    SELECT *,
           NTILE(10) OVER (ORDER BY revenue_risk_score DESC) AS risk_decile
    FROM fact_customer_churn
) f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_payment dp ON f.payment_key = dp.payment_key
WHERE di.internet_type = 'Fiber optic'
  AND f.risk_decile <= 3
  AND f.churned = 0
  AND f.service_adoption_score < 3
ORDER BY f.revenue_risk_score DESC;