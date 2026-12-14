"""Checks that the data embedded in the AI-generated dashboard matches the project's CSV files.
Run from the project root:  python ai_comparison/03_data_fidelity_check.py   (needs pandas, numpy)"""
import json
from pathlib import Path
import numpy as np
import pandas as pd

root = Path(__file__).resolve().parent.parent
html = (root / "ai_comparison" / "ai_generated_dashboard.html").read_text(encoding="utf-8")
D, _ = json.JSONDecoder().raw_decode(html[html.index("const D={") + 8:])
raw = root / "data" / "raw"
p = pd.read_csv(raw / "price_observations.csv")
c = pd.read_csv(raw / "countries.csv")
k = pd.read_csv(raw / "commodities.csv")
g = pd.read_csv(raw / "global_price_indices.csv")
p["m"] = p["observation_date"].str[:7]
m = p.groupby(["country_id", "commodity_id", "m"])[["price_local", "price_usd_per_unit"]].mean()
cid = {n: int(c.loc[c.country_name == n, "country_id"].iloc[0]) for n in (x["n"] for x in D["countries"])}
kid = {n: int(k.loc[k.commodity_name == n, "commodity_id"].iloc[0]) for n in (x["n"] for x in D["com"])}
worst = {"price_usd_per_unit": 0.0, "price_local": 0.0}
for ci, cn in enumerate(x["n"] for x in D["countries"]):
    for ki, kn in enumerate(x["n"] for x in D["com"]):
        for si, col in enumerate(["price_usd_per_unit", "price_local"]):
            ref = np.array([m.loc[(cid[cn], kid[kn], mo), col] for mo in D["months"]])
            worst[col] = max(worst[col], float(np.abs(np.array(D["P"][ci][ki][si]) - ref).max()))
idx = g.pivot(index="observation_date", columns="food_group", values="index_value")
worst_idx = max(float(np.abs(np.array(D["G"][f]) - idx[f].values).max()) for f in D["G"])
print("Series compared: 5 countries x 20 commodities x 50 months")
print("Max difference, USD price per unit :", round(worst["price_usd_per_unit"], 4))
print("Max difference, local price        :", round(worst["price_local"], 4))
print("Max difference, international index:", round(worst_idx, 4))
print("RESULT:", "embedded data matches the CSV files" if max(*worst.values(), worst_idx) < 0.001 else "DIFFERENCES FOUND")
