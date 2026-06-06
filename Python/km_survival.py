import pandas as pd
from sqlalchemy import create_engine
from lifelines import KaplanMeierFitter
import matplotlib.pyplot as plt

# -------------------------------
# 1. DB Connection (fix password encoding)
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

# Ensure correct types
df['churned'] = df['churned'].astype(int)

print("Data loaded:", df.shape)

# -------------------------------
# 3. Kaplan-Meier Plot
# -------------------------------
fig, ax = plt.subplots(figsize=(10, 6))

for contract in ['Month-to-month', 'One year', 'Two year']:
    mask = df['contract_type'] == contract

    kmf = KaplanMeierFitter()
    kmf.fit(
        durations=df.loc[mask, 'tenure_months'],
        event_observed=df.loc[mask, 'churned'],
        label=contract
    )

    kmf.plot_survival_function(ax=ax)

    # Print survival at key months
    for mo in [6, 12, 24, 36]:
        p = kmf.survival_function_at_times(mo).values[0]
        print(f'{contract:<18} | Month {mo:2d}: {p:.3f} ({p*100:.1f}%)')

# -------------------------------
# 4. Chart formatting
# -------------------------------
ax.set_title('Kaplan-Meier Survival by Contract Type')
ax.set_xlabel('Tenure (Months)')
ax.set_ylabel('Survival Probability')

# Highlight 12-month mark
ax.axvline(x=12, linestyle='--', color='grey', alpha=0.5)

plt.tight_layout()
plt.savefig('survival_curves.png', dpi=150)

print("\nChart saved as survival_curves.png")