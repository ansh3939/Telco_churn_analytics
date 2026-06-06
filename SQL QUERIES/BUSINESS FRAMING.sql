-- -- North Star Metric: Monthly Retained Revenue
SELECT
Churn,
COUNT(*) AS telco_churn_raw,
ROUND(AVG(Monthly_Charges), 2) AS avg_monthly,
ROUND(SUM(Monthly_Charges), 2) AS total_mrr
FROM telco_churn_raw
GROUP BY Churn;

-- -- Business Question 1: Which segments have high churn AND high revenue loss?
-- Revenue-weighted churn by contract type
SELECT
Contract,
COUNT(*) AS total,
SUM(CASE WHEN Churn='Yes' THEN 1 ELSE 0 END) AS churned,
ROUND(AVG(CASE WHEN Churn='Yes' THEN 1.0 ELSE 0 END)*100,2) AS churn_rate,
ROUND(AVG(Monthly_Charges), 2) AS avg_monthly,
ROUND(SUM(CASE WHEN Churn='Yes' THEN Monthly_Charges ELSE 0 END),2) AS lost_mrr
FROM telco_churn_raw
GROUP BY Contract
ORDER BY lost_mrr DESC;


-- -- Business Question 2: What is the cost of doing nothing for 12 months?
SELECT
ROUND(SUM(CASE WHEN Churn='Yes' THEN Monthly_Charges ELSE 0 END), 2) AS monthly_leakage,
ROUND(SUM(CASE WHEN Churn='Yes' THEN Monthly_Charges ELSE 0 END)*12, 2) AS annual_leakage
FROM telco_churn_raw;


-- -- Business Question 3: When in the lifecycle does churn spike?
SELECT
CASE
WHEN tenure BETWEEN 0 AND 6 THEN '0-6 months'
WHEN tenure BETWEEN 7 AND 12 THEN '7-12 months'
WHEN tenure BETWEEN 13 AND 24 THEN '13-24 months'
WHEN tenure BETWEEN 25 AND 48 THEN '25-48 months'
ELSE '49+ months'
END AS tenure_band,
COUNT(*) AS total,
SUM(CASE WHEN Churn='Yes' THEN 1 ELSE 0 END) AS churned,
ROUND(AVG(CASE WHEN Churn='Yes' THEN 1.0 ELSE 0 END)*100, 2) AS churn_rate
FROM telco_churn_raw
GROUP BY tenure_band
ORDER BY MIN(tenure);