import pandas as pd
from sqlalchemy import create_engine
from lifelines import CoxPHFitter

# -------------------------------
# 1) DB connection (encode @ -> %40)
# -------------------------------
engine = create_engine(
    'mysql+pymysql://root:Ansh%403904@localhost/telco_db'
)

# -------------------------------
# 2) Load modeling data (NUMERIC only)
# -------------------------------
query = """
SELECT 
    f.tenure_months AS T,
    f.churned AS E,
    f.monthly_charges,
    f.service_adoption_score,
    di.is_fiber,
    dp.is_auto_pay,
    CASE WHEN dc.contract_type='Month-to-month' THEN 1 ELSE 0 END AS is_m2m
FROM fact_customer_churn f
JOIN dim_contract dc ON f.contract_key = dc.contract_key
JOIN dim_internet di ON f.internet_key = di.internet_key
JOIN dim_payment dp ON f.payment_key = dp.payment_key
"""
df = pd.read_sql(query, engine)

# -------------------------------
# 3) Basic cleaning / types
# -------------------------------
df = df.dropna()
df['E'] = df['E'].astype(int)
for col in ['is_fiber', 'is_auto_pay', 'is_m2m']:
    df[col] = df[col].astype(int)

print("Data shape:", df.shape)

# -------------------------------
# 4) Fit Cox PH model
# -------------------------------
cph = CoxPHFitter()
cph.fit(df, duration_col='T', event_col='E')

# -------------------------------
# 5) Summary (HR, CI, p-values)
# -------------------------------
print("\n=== Cox PH Summary ===")
cph.print_summary()  # shows coef, exp(coef)=HR, CI, p

# Optional: clean table view
summary = cph.summary.copy()
summary['HR'] = summary['exp(coef)']
summary = summary[['HR', 'exp(coef) lower 95%', 'exp(coef) upper 95%', 'p']]
print("\nKey columns:")
print(summary.sort_values('HR', ascending=False))

# -------------------------------
# 6) Proportional hazards check
# -------------------------------
print("\n=== PH Assumption Check ===")
cph.check_assumptions(df, p_value_threshold=0.05)

# -------------------------------
# 7) Example: risk score for a few rows
# (partial hazard = relative risk)
# -------------------------------
sample = df.head(5).copy()
sample_risk = cph.predict_partial_hazard(sample)
print("\nSample relative risks:")
print(sample_risk)

# -------------------------------
# 8) Save model coefficients (optional)
# -------------------------------
summary.to_csv('cox_summary.csv', index=True)
print("\nSaved coefficients to cox_summary.csv")