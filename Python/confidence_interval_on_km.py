import pandas as pd
from sqlalchemy import create_engine
from lifelines import KaplanMeierFitter
import matplotlib.pyplot as plt

# -------------------------------
# 1. DB connection
# -------------------------------
engine = create_engine(
    'mysql+pymysql://root:Ansh%403904@localhost/telco_db'
)

# -------------------------------
# 2. Load data (THIS WAS MISSING)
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

print("Data loaded:", df.shape)

# -------------------------------
# 3. Kaplan-Meier + CI
# -------------------------------
kmf = KaplanMeierFitter()

mask = df['contract_type'] == 'Month-to-month'

kmf.fit(
    df.loc[mask, 'tenure_months'],
    df.loc[mask, 'churned'],
    label='Month-to-month'
)

# -------------------------------
# 4. Confidence Interval at 12 months
# -------------------------------
ci_12 = kmf.confidence_interval_survival_function_.loc[12]

print("\n95% Confidence Interval at Month 12:")
print(ci_12)

# -------------------------------
# 5. Plot with CI
# -------------------------------
ax = kmf.plot_survival_function(ci_show=True)

plt.title('KM Survival (Month-to-month) with 95% CI')
plt.xlabel('Months')
plt.ylabel('Survival Probability')

plt.savefig('survival_m2m_with_ci.png', dpi=150)
plt.show()

print("\nChart saved as survival_m2m_with_ci.png")


# Answer:
# 95% Confidence Interval at Month 12:
# Month-to-month_lower_0.95    0.687259
# Month-to-month_upper_0.95    0.718304
# Name: 12.0, dtype: float64