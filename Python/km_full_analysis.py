import pandas as pd
from sqlalchemy import create_engine
from lifelines import KaplanMeierFitter
from lifelines.statistics import multivariate_logrank_test, pairwise_logrank_test
import matplotlib.pyplot as plt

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
# 4) Plot survival curves + CI
# -------------------------------
fig, ax = plt.subplots(figsize=(10, 6))

for c in contracts:
    km_models[c].plot_survival_function(
        ax=ax,
        ci_show=True,
        ci_alpha=0.2
    )

ax.set_title('Kaplan–Meier Survival by Contract (95% CI)')
ax.set_xlabel('Tenure (Months)')
ax.set_ylabel('Survival Probability')
ax.axvline(x=12, linestyle='--', alpha=0.5)

plt.tight_layout()
plt.savefig('survival_all_contracts_ci.png', dpi=150)

# -------------------------------
# 5) Print survival + CI at key months
# -------------------------------
times = [6, 12, 24, 36]

print("\nSurvival + 95% CI at key months:")
for c in contracts:
    kmf = km_models[c]
    print(f"\n{c}:")
    for t in times:
        s = float(kmf.survival_function_at_times(t).values[0])

        ci_df = kmf.confidence_interval_survival_function_

        if t in ci_df.index:
            lo = float(ci_df.loc[t].iloc[0])
            hi = float(ci_df.loc[t].iloc[1])
        else:
            idx = ci_df.index.get_indexer([t], method='nearest')[0]
            lo = float(ci_df.iloc[idx, 0])
            hi = float(ci_df.iloc[idx, 1])

        print(f"  Month {t:2d}: S={s:.3f} (95% CI: {lo:.3f}–{hi:.3f})")

# -------------------------------
# 6) Numbers at risk
# -------------------------------
def at_risk_counts(kmf, times):
    et = kmf.event_table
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
# 7) Global log-rank test
# -------------------------------
print("\nGlobal Log-Rank Test:")

results = multivariate_logrank_test(
    event_durations=df['tenure_months'],
    groups=df['contract_type'],
    event_observed=df['churned']
)

print(results.summary)
print(f"\np-value: {results.p_value:.2e}")

# -------------------------------
# 8) Pairwise log-rank test
# -------------------------------
print("\nPairwise Log-Rank Test:")

pairwise = pairwise_logrank_test(
    df['tenure_months'],
    df['contract_type'],
    df['churned']
)

print(pairwise.summary)

# -------------------------------
# 9) Show plot
# -------------------------------
plt.show()

print("\nChart saved as survival_all_contracts_ci.png")