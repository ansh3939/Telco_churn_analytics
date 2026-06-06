-- -- Feature 1: Tenure Band
ALTER TABLE fact_customer_churn ADD COLUMN tenure_band VARCHAR(15);

UPDATE fact_customer_churn
SET tenure_band = CASE
WHEN tenure_months BETWEEN 0 AND 6 THEN 'Onboarding'
WHEN tenure_months BETWEEN 7 AND 12 THEN 'Settling'
WHEN tenure_months BETWEEN 13 AND 24 THEN 'Established'
WHEN tenure_months BETWEEN 25 AND 48 THEN 'Loyal'
ELSE 'Champion'
END;

-- Validate: group by band and check churn rate
SELECT tenure_band, COUNT(*) AS customers,
ROUND(AVG(churned)*100, 2) AS churn_pct
FROM fact_customer_churn
GROUP BY tenure_band
ORDER BY MIN(tenure_months);


-- --Feature 2: Service Adoption Score
ALTER TABLE fact_customer_churn ADD COLUMN service_adoption_score TINYINT;
UPDATE fact_customer_churn
SET service_adoption_score =
(CASE WHEN online_security = 1 THEN 1 ELSE 0 END) +
(CASE WHEN online_backup = 1 THEN 1 ELSE 0 END) +
(CASE WHEN device_protection = 1 THEN 1 ELSE 0 END) +
(CASE WHEN tech_support = 1 THEN 1 ELSE 0 END) +
(CASE WHEN streaming_tv = 1 THEN 1 ELSE 0 END) +
(CASE WHEN streaming_movies = 1 THEN 1 ELSE 0 END);


SELECT service_adoption_score AS score, COUNT(*) AS customers,
ROUND(AVG(churned)*100, 2) AS churn_pct
FROM fact_customer_churn
GROUP BY score 
ORDER BY score;


-- -- Feature 3: Revenue Risk Score
ALTER TABLE fact_customer_churn ADD COLUMN revenue_risk_score DECIMAL(5,4);
UPDATE fact_customer_churn
SET revenue_risk_score = ROUND(
(monthly_charges / 118.75) * CASE
-- how high is their bill vs max
WHEN contract_key = 1 THEN 1.0 -- Month-to-month = maximum risk
WHEN contract_key = 2 THEN 0.5 -- One year = medium risk
ELSE 0.1 -- Two year = low risk
END *
(1 - (tenure_months / 72.0)), -- newer customers = higher risk
4);
SELECT MIN(revenue_risk_score) AS min_score,
MAX(revenue_risk_score) AS max_score,
ROUND(AVG(revenue_risk_score),4) AS avg_score
FROM fact_customer_churn;

-- -- Feature 4 -- Survival-Weighted CLV
ALTER TABLE fact_customer_churn
ADD COLUMN clv_survival_weighted DECIMAL(10,2);

SELECT churned,
ROUND(AVG(clv_survival_weighted), 2) AS avg_clv
FROM fact_customer_churn
GROUP BY churned;


-- -- Feature 5 -- High Risk Flag
ALTER TABLE fact_customer_churn ADD COLUMN is_high_risk TINYINT DEFAULT 0;

UPDATE fact_customer_churn
SET is_high_risk = 1
WHERE contract_key = 1 -- Month-to-month
AND tenure_months <= 12 -- Early tenure
AND monthly_charges > 65; -- Above-median charges
SELECT is_high_risk, COUNT(*) AS n,
ROUND(AVG(churned)*100,2) AS churn_pct
FROM fact_customer_churn GROUP BY is_high_risk;


-- -- Feature 6: Payment risk flag
ALTER TABLE fact_customer_churn ADD COLUMN payment_risk_flag TINYINT DEFAULT 0;

-- Must JOIN dim_payment since payment_method is not in the fact table
UPDATE fact_customer_churn f
JOIN dim_payment dp ON f.payment_key = dp.payment_key
SET f.payment_risk_flag = 1
WHERE dp.payment_method = 'Electronic check';
SELECT payment_risk_flag, COUNT(*) AS n,
ROUND(AVG(churned)*100,2) AS churn_pct
FROM fact_customer_churn GROUP BY payment_risk_flag;
