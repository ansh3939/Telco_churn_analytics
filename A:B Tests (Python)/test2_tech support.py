# ----------------------------------
# Test 2: Tech Support A/B Test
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
# Fiber + Month-to-month + active
# -------------------------------
df = pd.read_sql("""
SELECT 
    f.customer_key,
    f.monthly_charges,
    f.tenure_months
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_internet di ON f.internet_key = di.internet_key
WHERE dc.contract_type = 'Month-to-month'
  AND di.internet_type = 'Fiber optic'
  AND f.churned = 0
""", engine)

print("Loaded customers:", df.shape)

# -------------------------------
# 3. Random split (A/B)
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
# 6. Simulate churn outcomes
# control = 56.8%, treatment = 46.8%
# -------------------------------
df['churned_simulated'] = np.where(
    df['group'] == 'control',
    np.random.rand(len(df)) < 0.568,
    np.random.rand(len(df)) < 0.468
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
churn_rates = results['sum'] / results['count']

print("\nChurn Rates:")
print(churn_rates.round(3))

# -------------------------------
# 9. Statistical test (p-value)
# -------------------------------
control_churned = results.loc['control', 'sum']
control_total   = results.loc['control', 'count']

treatment_churned = results.loc['treatment', 'sum']
treatment_total   = results.loc['treatment', 'count']

z_stat, p_value = proportions_ztest(
    [treatment_churned, control_churned],
    [treatment_total, control_total],
    alternative='smaller'   # treatment < control
)

print("\nStatistical Test:")
print(f"Z-stat: {z_stat:.3f}")
print(f"P-value: {p_value:.4f}")

# -------------------------------
# 10. Decision
# -------------------------------
if p_value < 0.05:
    print("\nConclusion: Reject H0 → Tech Support reduces churn")
else:
    print("\nConclusion: Fail to reject H0 → No significant effect")