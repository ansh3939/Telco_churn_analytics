import pandas as pd
from sqlalchemy import create_engine
from lifelines import KaplanMeierFitter
import matplotlib.pyplot as plt
import numpy as np

# -------------------------------
# 1) DB connection (encode @ -> %40)
# -------------------------------
engine = create_engine(
    'mysql+pymysql://root:Ansh%403904@localhost/telco_db'
)

# -------------------------------
# 2) Load data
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
df['churned'] = df['churned'].astype(int)

print("Data loaded:", df.shape)

# -------------------------------
# 3) Fit KM for each contract
# -------------------------------
contracts = ['Month-to-month', 'One year', 'Two year']
km_models = {}

for c in contracts:
    mask = df['contract_type'] == c
    kmf = KaplanMeierFitter()
    kmf.fit(
        durations=df.loc[mask, 'tenure_months'],
        event_observed=df.loc[mask, 'churned'],
        label=c
    )
    km_models[c] = kmf

# -------------------------------
# 4) Plot survival curves + 95% CI
# -------------------------------
fig, ax = plt.subplots(figsize=(10, 6))

for c in contracts:
    km_models[c].plot_survival_function(
        ax=ax,
        ci_show=True,          # shaded CI
        ci_alpha=0.2
    )

ax.set_title('Kaplan–Meier Survival by Contract (95% CI)')
ax.set_xlabel('Tenure (Months)')
ax.set_ylabel('Survival Probability')
ax.axvline(x=12, linestyle='--', alpha=0.5)  # highlight 12 months

# -------------------------------
# 5) Print S(t) and CI at key months
# -------------------------------
times = [6, 12, 24, 36]

print("\nSurvival + 95% CI at key months:")
for c in contracts:
    kmf = km_models[c]
    print(f"\n{c}:")
    for t in times:
        # survival estimate at t
        s = float(kmf.survival_function_at_times(t).values[0])

        # CI at t (guard if t not in index → use nearest)
        ci_df = kmf.confidence_interval_survival_function_
        if t in ci_df.index:
            lo = float(ci_df.loc[t].iloc[0])
            hi = float(ci_df.loc[t].iloc[1])
        else:
            # nearest time point
            idx = ci_df.index.get_indexer([t], method='nearest')[0]
            lo = float(ci_df.iloc[idx, 0])
            hi = float(ci_df.iloc[idx, 1])

        print(f"  Month {t:2d}: S={s:.3f} (95% CI: {lo:.3f}–{hi:.3f})")

# -------------------------------
# 6) Numbers at risk (impressive)
# -------------------------------
def at_risk_counts(kmf, times):
    et = kmf.event_table  # has 'at_risk' by timeline
    out = []
    for t in times:
        if t in et.index:
            out.append(int(et.loc[t, 'at_risk']))
        else:
            idx = et.index.get_indexer([t], method='nearest')[0]
            out.append(int(et.iloc[idx]['at_risk']))
    return out

risk_times = [0, 6, 12, 24, 36]
print("\nNumber at risk:")
for c in contracts:
    counts = at_risk_counts(km_models[c], risk_times)
    pairs = ", ".join([f"{t}m:{n}" for t, n in zip(risk_times, counts)])
    print(f"  {c:<18} | {pairs}")

# -------------------------------
# 7) Save chart
# -------------------------------
plt.tight_layout()
plt.savefig('survival_all_contracts_ci.png', dpi=150)
plt.show()

print("\nChart saved as survival_all_contracts_ci.png")