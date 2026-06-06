-- -- Cohort Analysis
SELECT
f.tenure_band,
COUNT(*) AS customers,
ROUND(AVG(f.churned)*100, 2) AS churn_rate,
ROUND(AVG(f.monthly_charges), 2) AS avg_monthly,
ROUND(AVG(f.service_adoption_score), 2) AS avg_adoption,
ROUND(SUM(CASE WHEN dc.contract_type='Month-to-month' THEN 1 ELSE 0 END)
*100.0/COUNT(*), 2) AS m2m_pct
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
GROUP BY f.tenure_band
ORDER BY MIN(f.tenure_months);

-- Early-stage + High-risk + Low-adoption + Still active customers
SELECT 
    f.customer_key,
    f.tenure_band,
    f.tenure_months,
    f.monthly_charges,
    f.service_adoption_score,
    f.revenue_risk_score,
    dc.contract_type,
    di.internet_type,
    dp.payment_method
FROM (
    SELECT *,
           NTILE(10) OVER (ORDER BY revenue_risk_score DESC) AS risk_decile
    FROM fact_customer_churn
) f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_payment dp ON f.payment_key = dp.payment_key
WHERE 
-- Early lifecycle
f.tenure_band IN ('Onboarding', 'Settling')
-- High risk
AND f.risk_decile <= 3
-- Still active (can be saved)
AND f.churned = 0
-- Low engagement
AND f.service_adoption_score < 3
ORDER BY f.revenue_risk_score DESC;


-- Early Churn Signal Detection

SELECT
di.internet_type,
dc.contract_type,
f.tech_support,
COUNT(*) AS customers,
ROUND(AVG(f.churned)*100, 2) AS churn_rate
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE f.tenure_months <= 6
GROUP BY di.internet_type, dc.contract_type, f.tech_support
HAVING COUNT(*) >= 20
ORDER BY churn_rate DESC
LIMIT 5;


-- RFM-Style Segmentation
SELECT 
CASE
WHEN f.tenure_months>=25 AND f.service_adoption_score>=3
AND f.monthly_charges>=65 THEN 'Champions'
WHEN f.tenure_months>=13 AND f.service_adoption_score>=2
AND f.monthly_charges>=55 THEN 'Loyal High Value'
WHEN f.tenure_months<=12 AND f.monthly_charges>=65
AND f.service_adoption_score<=1 THEN 'High Risk New'
WHEN f.tenure_months<=12 AND f.monthly_charges<65 THEN 'Developing'
WHEN f.tenure_months>=13 AND f.service_adoption_score=0 THEN 'Disengaged'
ELSE 'Mid Tier'
END AS segment,
COUNT(*) AS customers,
ROUND(AVG(f.churned)*100, 2) AS churn_rate,
ROUND(AVG(f.monthly_charges), 2) AS avg_monthly
FROM fact_customer_churn f
GROUP BY segment ORDER BY churn_rate DESC;


-- Segmentation Table
CREATE TABLE customer_segments (
    customer_key VARCHAR(20) PRIMARY KEY,
    segment VARCHAR(50),
    risk_score DECIMAL(6,3),
    value_score DECIMAL(6,2),
    priority INT,
    recommended_action VARCHAR(255),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO customer_segments (
    customer_key,
    segment,
    risk_score,
    value_score,
    priority,
    recommended_action
)
SELECT 
    f.customer_key,

    CASE
        WHEN f.tenure_months <= 6 
             AND f.service_adoption_score <= 1 
             AND f.monthly_charges >= 65
             AND f.churned = 0
        THEN 'High Risk New'

        WHEN f.tenure_months <= 12 
             AND f.service_adoption_score <= 2
        THEN 'Developing'

        WHEN f.tenure_months >= 25 
             AND f.service_adoption_score >= 3 
             AND f.monthly_charges >= 70
        THEN 'Champions'

        WHEN f.tenure_months >= 13 
             AND f.service_adoption_score >= 2 
             AND f.monthly_charges >= 55
        THEN 'Loyal High Value'

        WHEN f.service_adoption_score = 0
        THEN 'Disengaged'

        ELSE 'Mid Tier'
    END,

    f.revenue_risk_score,

    (f.monthly_charges * f.service_adoption_score),

    CASE
        WHEN f.revenue_risk_score >= 0.8 THEN 1
        WHEN f.revenue_risk_score >= 0.6 THEN 2
        ELSE 3
    END,

    CASE
        WHEN f.tenure_months <= 6 
             AND f.service_adoption_score <= 1 
        THEN 'Immediate retention call + offer tech support'

        WHEN f.tenure_months <= 12 
        THEN 'Onboarding improvement + upsell services'

        WHEN f.service_adoption_score = 0
        THEN 'Re-engagement email campaign'

        WHEN f.tenure_months >= 25 
        THEN 'Loyalty rewards + referral program'

        ELSE 'General engagement campaign'
    END
FROM fact_customer_churn f;


select * from customer_segments;

CREATE VIEW customer_segments_with_decile AS
SELECT 
    cs.*,
    NTILE(10) OVER (ORDER BY cs.risk_score DESC) AS risk_decile
FROM customer_segments cs;


-- CRM targeting list
SELECT *
FROM customer_segments_with_decile
WHERE risk_decile <= 3
  AND priority = 1
ORDER BY risk_score DESC;



-- -- Early Churn Signal Detection
SELECT
di.internet_type,
dc.contract_type,
f.tech_support,
COUNT(*) AS customers,
ROUND(AVG(f.churned)*100, 2) AS churn_rate
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE f.tenure_months <= 6
GROUP BY di.internet_type, dc.contract_type, f.tech_support
HAVING COUNT(*) >= 20
ORDER BY churn_rate DESC
LIMIT 5;

-- query to get all customers from early churn detection
SELECT 
    f.customer_key,
    f.tenure_months,
    f.monthly_charges,
    f.service_adoption_score,
    f.churned,
    di.internet_type,
    dc.contract_type,
    f.tech_support
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_contract dc ON f.contract_key = dc.contract_key
WHERE f.tenure_months <= 6
  AND di.internet_type = 'Fiber optic'
  AND dc.contract_type = 'Month-to-month'
  AND f.tech_support = 0;

