# ----------------------------------
# Test 4: Service Adoption Nudge A/B Test
# ----------------------------------

import pandas as pd
import numpy as np
from sqlalchemy import create_engine
from statsmodels.stats.proportion import proportions_ztest

# -------------------------------
# 1. Connect to MySQL
# -------------------------------
engine = create_engine('mysql+pymysql://root:Ansh%403904@localhost/telco_db')

# -------------------------------
# 2. Pull eligible customers
# Internet users with ZERO adoption
# -------------------------------
df = pd.read_sql("""
SELECT 
    f.customer_key,
    f.monthly_charges,
    f.tenure_months,
    f.service_adoption_score
FROM fact_customer_churn f
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE di.internet_type != 'No'
  AND f.service_adoption_score = 0
  AND f.churned = 0
""", engine)

print("Loaded customers:", df.shape)

# -------------------------------
# 3. Random split
# -------------------------------
np.random.seed(42)

df['group'] = np.where(
    np.random.rand(len(df)) < 0.5,
    'treatment',
    'control'
)

# -------------------------------
# 4. Check split
# -------------------------------
print("\nGroup split:")
print(df['group'].value_counts())

# -------------------------------
# 5. Balance check
# -------------------------------
print("\nBalance check:")
print(
    df.groupby('group').agg(
        customers=('customer_key','count'),
        avg_monthly=('monthly_charges','mean'),
        avg_tenure=('tenure_months','mean')
    ).round(2)
)

# -------------------------------
# 6. Simulate churn
# control = low engagement → high churn
# treatment = adoption → lower churn
# -------------------------------
p_control = 0.60   # no adoption
p_treatment = 0.45 # after adoption nudge

df['churned_simulated'] = np.where(
    df['group'] == 'control',
    np.random.rand(len(df)) < p_control,
    np.random.rand(len(df)) < p_treatment
)

# -------------------------------
# 7. Results
# -------------------------------
results = df.groupby('group')['churned_simulated'].agg(['sum','count'])

print("\nResults:")
print(results)

# -------------------------------
# 8. Churn rates
# -------------------------------
rates = results['sum'] / results['count']

print("\nChurn Rates:")
print(rates.round(3))

# -------------------------------
# 9. Statistical test
# -------------------------------
control_churned = results.loc['control', 'sum']
control_total   = results.loc['control', 'count']

treatment_churned = results.loc['treatment', 'sum']
treatment_total   = results.loc['treatment', 'count']

z_stat, p_value = proportions_ztest(
    [treatment_churned, control_churned],
    [treatment_total, control_total],
    alternative='smaller'
)

print("\nStatistical Test:")
print(f"Z-stat: {z_stat:.3f}")
print(f"P-value: {p_value:.4f}")

# -------------------------------
# 10. Decision
# -------------------------------
if p_value < 0.05:
    print("\nConclusion: Reject H0 → Service adoption reduces churn")
else:
    print("\nConclusion: Fail to reject H0 → No significant effect")