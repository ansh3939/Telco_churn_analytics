import pandas as pd
from sqlalchemy import create_engine
from lifelines.statistics import multivariate_logrank_test, pairwise_logrank_test

# -------------------------------
# 1. MySQL connection
# IMPORTANT: @ → %40
# -------------------------------
engine = create_engine(
    'mysql+pymysql://root:Ansh%403904@localhost/telco_db'
)

# -------------------------------
# 2. Load data
# -------------------------------
query = """
SELECT 
    f.tenure_months,
    f.churned,
    dc.contract_type
FROM fact_customer_churn f
JOIN dim_contract dc 
    ON f.contract_key = dc.contract_key
"""

df = pd.read_sql(query, engine)

# Ensure correct data types
df['churned'] = df['churned'].astype(int)

print("Data loaded:", df.shape)
print("Contract types:", df['contract_type'].unique())

# -------------------------------
# 3. Run Log-Rank Test
# -------------------------------
results = multivariate_logrank_test(
    event_durations=df['tenure_months'],
    groups=df['contract_type'],
    event_observed=df['churned']
)

# -------------------------------
# 4. Print Results
# -------------------------------
print("\n=== Log-Rank Test (All Groups) ===")
print(results.summary)

print(f"\nP-value: {results.p_value:.2e}")

# -------------------------------
# 5. Interpretation
# -------------------------------
if results.p_value < 0.05:
    print("\nConclusion: Reject H0 → Survival differs significantly across contract types")
else:
    print("\nConclusion: Fail to reject H0 → No significant difference")

# -------------------------------
# 6. (Optional) Pairwise Comparison
# -------------------------------
print("\n=== Pairwise Log-Rank Test ===")

pairwise = pairwise_logrank_test(
    df['tenure_months'],
    df['contract_type'],
    df['churned']
)

print(pairwise.summary)