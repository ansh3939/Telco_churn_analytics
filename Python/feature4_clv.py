import pandas as pd
from sqlalchemy import create_engine, text

# -------------------------------
# 1. Survival probabilities
# -------------------------------
surv_12 = {
    'Month-to-month': 0.631,
    'One year': 0.928,
    'Two year': 0.984
}

# -------------------------------
# 2. MySQL connection
# IMPORTANT: @ → %40 in password
# -------------------------------
engine = create_engine(
    'mysql+pymysql://root:Ansh%403904@localhost/telco_db'
)

# -------------------------------
# 3. Fetch data from MySQL
# -------------------------------
query = """
SELECT 
    f.customer_key,
    f.total_charges,
    f.monthly_charges,
    f.churned,
    dc.contract_type
FROM fact_customer_churn f
JOIN dim_contract dc 
    ON f.contract_key = dc.contract_key
"""

df = pd.read_sql(query, engine)

print("Data loaded:", df.shape)

# -------------------------------
# 4. Map survival probability
# -------------------------------
df['surv_prob'] = df['contract_type'].map(surv_12)

# churned customers → no future revenue
df.loc[df['churned'] == 1, 'surv_prob'] = 0.0

# -------------------------------
# 5. Compute CLV
# -------------------------------
df['clv'] = (
    df['total_charges'].fillna(0) +
    df['monthly_charges'] * df['surv_prob'] * 12
).round(2)

print("CLV calculated")

# -------------------------------
# 6. Write back to MySQL (FIXED)
# -------------------------------
with engine.begin() as conn:
    for _, row in df.iterrows():
        conn.execute(
            text("""
                UPDATE fact_customer_churn
                SET clv_survival_weighted = :clv
                WHERE customer_key = :customer_key
            """),
            {
                "clv": float(row['clv']),
                "customer_key": row['customer_key']
            }
        )

print("Done. Rows updated:", len(df))