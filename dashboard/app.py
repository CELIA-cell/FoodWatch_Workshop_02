"""FoodWatch dashboard (5 pages). Run from the project root:  streamlit run dashboard/app.py"""
import pandas as pd
import plotly.express as px
import plotly.graph_objects as go
import streamlit as st
from plotly.subplots import make_subplots

import data  # noqa: E402

TOMATO, GOLD, OLIVE, TEAL, ORANGE, PLUM, BROWN, CREAM = "#d8452c", "#e5a823", "#5e8c3a", "#3e86a0", "#e9772e", "#8e3b5a", "#3a2a1f", "#f3e9da"
PALETTE = [OLIVE, TOMATO, GOLD, TEAL, ORANGE, PLUM]
st.set_page_config(page_title="FoodWatch", page_icon="🌾", layout="wide")
st.markdown(f"""<style>
@import url('https://fonts.googleapis.com/css2?family=Fraunces:wght@600;800&display=swap');
.stApp {{background:#fbf6ec;}} h1,h2,h3 {{font-family:'Fraunces',Georgia,serif !important;color:{BROWN};}}
[data-testid=stSidebar] {{background:{CREAM};}} [data-testid=stHeader] {{background:transparent;}}
[data-baseweb=tag] {{background:{OLIVE} !important;}} [data-baseweb=tag] span {{color:#fff !important;}}
[data-baseweb=radio] input:checked + div {{background:{OLIVE} !important;border-color:{OLIVE} !important;}}
.stButton>button {{background:{OLIVE};color:#fff;border:0;border-radius:8px;}}
[data-testid=stDataFrame] {{border:1px solid #e6d9c3;border-radius:10px;}}
.card {{background:#fffdf8;border:1px solid #e6d9c3;border-left:6px solid var(--c);border-radius:12px;padding:14px 16px;box-shadow:0 2px 6px rgba(58,42,31,.07)}}
.card .l {{font-size:.78rem;color:#7b6a5a;text-transform:uppercase;letter-spacing:.05em}}
.card .v {{font-family:'Fraunces',Georgia,serif;font-size:1.8rem;color:{BROWN};line-height:1.2}} .card .s {{font-size:.82rem;color:#7b6a5a}}
.note {{background:#fff3d6;border-left:6px solid {GOLD};padding:10px 14px;border-radius:8px;color:{BROWN};font-size:.9rem}}
.lvl {{border-radius:12px;padding:12px 14px;color:#fff;opacity:.45}} .lvl.on {{opacity:1;box-shadow:0 0 0 3px {BROWN}}}
</style>""", unsafe_allow_html=True)


def card(col, label, value, sub="", color=OLIVE):
    col.markdown(f'<div class="card" style="--c:{color}"><div class="l">{label}</div><div class="v">{value}</div><div class="s">{sub}</div></div>', unsafe_allow_html=True)


def style(fig, h=380):
    fig.update_layout(height=h, paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)", colorway=PALETTE,
                      font=dict(color=BROWN), margin=dict(l=10, r=10, t=50, b=10), legend_title_text="",
                      title_font=dict(family="Fraunces, Georgia, serif", size=18, color=BROWN))
    fig.update_xaxes(gridcolor="#eadfca", linecolor="#d9c9ae", zeroline=False)
    fig.update_yaxes(gridcolor="#eadfca", linecolor="#d9c9ae", zeroline=False)
    return fig


@st.cache_data(ttl=600)
def get_data():
    return data.load_monthly(), data.load_obs(), data.load_indices()


try:
    m, obs, idx = get_data()
except Exception as e:  # no silent fallback: the dashboard must show the real problem
    st.title("🌾 FoodWatch")
    st.error("Cannot load the data from PostgreSQL.")
    st.code(str(e)[:700])
    st.markdown("**Check:** 1) PostgreSQL is running; 2) `dashboard/.env` (or `backend/.env`) has the right `DATABASE_URL`; "
                "3) the views exist: run `database/04_views.sql`; 4) test with `python dashboard/check_db.py`.")
    st.stop()
SYN = '<div class="note">⚠️ <b>Synthetic data.</b> All figures describe a generated teaching dataset, not real prices or real household affordability.</div>'
st.sidebar.title("🌾 FoodWatch")
page = st.sidebar.radio("Page", ["1 · Overview", "2 · Price trends", "3 · Commodities & volatility", "4 · Countries & markets", "5 · Affordability"])
st.sidebar.caption(f"Data source: {data.source_name()}")
if not data.use_csv():
    with st.sidebar.expander("🟢 Live database check"):
        st.table(pd.Series(data.db_status(), name="rows"))
if st.sidebar.button("↻ Reload data"):
    st.cache_data.clear(); st.rerun()
last = m["month_date"].max()
lastlbl = last.strftime("%B %Y")

# ------------------------------------------------------------------ 1 Overview
if page.startswith("1"):
    st.title("Overview & executive summary")
    thr = st.sidebar.slider("Alert threshold (monthly rise, %)", 3, 15, 10)
    ch = data.last_month_changes(m)
    piv = idx.pivot_table(index="observation_date", values="index_value", aggfunc="mean")["index_value"]
    now, prev, yr = piv.iloc[-1], piv.iloc[-2], piv.iloc[-13]
    alerts = int((ch["mom_pct"] > thr).sum())
    c = st.columns(4)
    card(c[0], "Observations", f"{len(obs):,}", f"{obs['commodity_name'].nunique()} commodities · {obs['month_date'].nunique()} months", OLIVE)
    card(c[1], "Countries · markets", f"{obs['country_name'].nunique()} · {obs['market_name'].nunique()}", "Algeria, Morocco, Tunisia, Egypt, France", TEAL)
    card(c[2], f"FAO-style index ({lastlbl})", f"{now:.1f}", f"MoM {now / prev * 100 - 100:+.1f} % · YoY {now / yr * 100 - 100:+.1f} %", GOLD)
    card(c[3], "Commodities on alert", f"{alerts}", f"average monthly rise above {thr} % in {lastlbl}", TOMATO)
    st.write("")
    l, r = st.columns([3, 2])
    with l:
        st.plotly_chart(style(px.line(idx, x="observation_date", y="index_value", color="food_group", title="International price indices by food group (synthetic)",
                                      labels={"observation_date": "", "index_value": "Index"})), use_container_width=True)
    with r:
        st.subheader(f"Top 5 / Bottom 5, {lastlbl}")
        s = ch.sort_values("mom_pct", ascending=False)
        t = pd.concat([s.head(5), s.tail(5)]).rename(columns={"commodity_name": "Commodity", "category": "Category", "mom_pct": "MoM %"})
        t["MoM %"] = t["MoM %"].round(2)
        st.dataframe(t, hide_index=True, use_container_width=True, height=390)
    full = data.commodity_stats(m)
    st.markdown(f"""<div class="note"><b>Key findings.</b> Largest cumulative price rise: <b>{full.loc[full['pct_change'].idxmax(), 'commodity_name']}</b> ({full['pct_change'].max():+.1f} % over the period).
    Most volatile: <b>{full.loc[full['volatility'].idxmax(), 'commodity_name']}</b> ({full['volatility'].max():.1f} pts of monthly standard deviation).
    Average cumulative change across commodities: {full['pct_change'].mean():+.1f} %.</div>""", unsafe_allow_html=True)
    st.write(""); st.markdown(SYN, unsafe_allow_html=True)

# ------------------------------------------------------------------ 2 Trends
elif page.startswith("2"):
    st.title("Price trends & temporal evolution")
    c = st.columns(5)
    countries = c[0].multiselect("Country", sorted(obs["country_name"].unique()), default=["Algeria"])
    mk = sorted(obs[obs["country_name"].isin(countries)]["market_name"].unique()) if countries else sorted(obs["market_name"].unique())
    markets = c[1].multiselect("Market", mk)
    cat = c[2].selectbox("Category", ["All"] + sorted(obs["category"].unique()))
    pool = obs if cat == "All" else obs[obs["category"] == cat]
    item = c[3].selectbox("Commodity", sorted(pool["commodity_name"].unique()))
    months = sorted(obs["month_date"].dt.strftime("%Y-%m").unique())
    a, b = c[4].select_slider("Period", options=months, value=(months[0], months[-1]))
    f = obs[(obs["commodity_name"] == item) & obs["month_date"].between(pd.Timestamp(a + "-01"), pd.Timestamp(b + "-01"))]
    if countries:
        f = f[f["country_name"].isin(countries)]
    if markets:
        f = f[f["market_name"].isin(markets)]
    if f.empty:
        st.info("No data for this selection."); st.stop()
    col = "price_local" if f["country_name"].nunique() == 1 else "price_usd_per_unit"
    lbl = f["unit"].iloc[0]
    cur = "local currency" if col == "price_local" else "USD"
    ser = f.groupby("month_date", as_index=False)[col].mean()
    ser["mom"] = ser[col].pct_change() * 100
    fig = make_subplots(specs=[[{"secondary_y": True}]])
    fig.add_bar(x=ser["month_date"], y=ser["mom"], name="MoM %", marker_color=GOLD, opacity=.55, secondary_y=True)
    fig.add_scatter(x=ser["month_date"], y=ser[col], name=f"Price per {lbl} ({cur})", line=dict(color=OLIVE, width=3), secondary_y=False)
    mx = max(ser["mom"].abs().max(), 1) * 1.25
    fig.update_yaxes(range=[-mx, mx], ticksuffix=" %", showgrid=False, secondary_y=True)
    fig.update_layout(title=f"{item}: monthly price and month-over-month change")
    st.plotly_chart(style(fig, 400), use_container_width=True)
    l, r = st.columns(2)
    with l:
        y = ser.assign(year=ser["month_date"].dt.year, month=ser["month_date"].dt.month)
        yrs = sorted(y["year"].unique())
        n = st.selectbox("Year N (compared with N-1)", yrs[::-1])
        z = y[y["year"].isin([n, n - 1])].assign(Year=lambda d: d["year"].astype(str))
        st.plotly_chart(style(px.line(z, x="month", y=col, color="Year", markers=True, title="Year N vs year N-1", labels={"month": "Month", col: "Price"}), 330), use_container_width=True)
    with r:
        yy = data.yoy_matrix(m[m["country_name"].isin(countries)] if countries else m)
        st.plotly_chart(style(px.imshow(yy.round(1), color_continuous_scale=[OLIVE, "#fffdf8", TOMATO], color_continuous_midpoint=0, aspect="auto", text_auto=".1f",
                                        title="Annual price change (%), commodity × year", labels={"color": "%"}), 330), use_container_width=True)
    st.caption("The last year of the data is partial (January and February only). Prices are local currency per country; averaged in USD when several countries are selected.")

# ------------------------------------------------------------------ 3 Commodities
elif page.startswith("3"):
    st.title("Commodity & volatility analysis")
    country = st.sidebar.selectbox("Country", ["All countries"] + sorted(m["country_name"].unique()))
    mm = m if country == "All countries" else m[m["country_name"] == country]
    st_ = data.commodity_stats(mm)
    ch12 = data.change_over(mm, 12).groupby("commodity_name")["pct"].mean()
    st_["rise12"] = st_["commodity_name"].map(ch12)
    st_["usd"] = st_["commodity_name"].map(mm.groupby("commodity_name")["avg_price_usd_per_unit"].mean())
    v, h = st_.loc[st_.volatility.idxmax()], st_.loc[st_.rise12.idxmax()]
    c = st.columns(3)
    card(c[0], "Most volatile commodity", v["commodity_name"], f"{v['volatility']:.1f} pts (std. dev. of monthly changes)", TOMATO)
    card(c[1], "Strongest 12-month rise", h["commodity_name"], f"{h['rise12']:+.1f} % since {(last - pd.DateOffset(months=12)).strftime('%b %Y')}", ORANGE)
    card(c[2], "Average cumulative change", f"{st_['pct_change'].mean():+.1f} %", "all commodities, whole period", OLIVE)
    st.write("")
    l, r = st.columns([3, 2])
    with l:
        fig = px.scatter(st_, x="pct_change", y="volatility", size="usd", color="category", text="commodity_name", title="Risk map: price rise vs volatility",
                         labels={"pct_change": "Cumulative price change (%)", "volatility": "Volatility (pts)", "usd": "Avg price (USD)"})
        fig.add_vline(x=st_["pct_change"].median(), line_dash="dot", line_color="#b5a18e"); fig.add_hline(y=st_["volatility"].median(), line_dash="dot", line_color="#b5a18e")
        fig.update_traces(textposition="top center"); st.plotly_chart(style(fig, 470), use_container_width=True)
        st.caption("Top-right quadrant (above both medians): high rise and high volatility, the first candidates for monitoring. Bubble size: average USD price.")
    with r:
        t = st_.sort_values("volatility", ascending=False).head(10)
        st.plotly_chart(style(px.bar(t, x="volatility", y="commodity_name", orientation="h", color="category", title="Top 10 by volatility",
                                     labels={"volatility": "Volatility (pts)", "commodity_name": ""}).update_yaxes(autorange="reversed"), 470), use_container_width=True)

# ------------------------------------------------------------------ 4 Countries
elif page.startswith("4"):
    st.title("Country & market comparison")
    st.markdown('<div class="note">💱 Local currencies are <b>not comparable</b> (1 DZD ≠ 1 EUR). Comparisons use USD per unit, with fixed illustrative exchange rates, or indexed series (base 100).</div>', unsafe_allow_html=True)
    item = st.selectbox("Commodity", sorted(m["commodity_name"].unique()), index=sorted(m["commodity_name"].unique()).index("Wheat flour"))
    w = m[m["commodity_name"] == item]
    geo = {"Algeria": (28.0, 2.6), "Morocco": (31.8, -7.1), "Tunisia": (34.0, 9.0), "Egypt": (26.8, 30.8), "France": (46.6, 2.5)}
    g = w.groupby("country_name", as_index=False)["avg_price_usd_per_unit"].mean()
    g["lat"], g["lon"] = g["country_name"].map(lambda k: geo[k][0]), g["country_name"].map(lambda k: geo[k][1])
    l, r = st.columns([2, 3])
    with l:
        fig = px.scatter_geo(g, lat="lat", lon="lon", size="avg_price_usd_per_unit", color="avg_price_usd_per_unit", hover_name="country_name", color_continuous_scale=[OLIVE, GOLD, TOMATO],
                             title=f"Average USD price per {w['unit'].iloc[0]}", labels={"avg_price_usd_per_unit": "USD"}, size_max=38)
        fig.update_geos(fitbounds="locations", showcountries=True, countrycolor="#d9c9ae", bgcolor="rgba(0,0,0,0)", landcolor="#f3e9da")
        st.plotly_chart(style(fig, 420), use_container_width=True)
    with r:
        base = w.pivot(index="month_date", columns="country_name", values="avg_price_local")
        base = base / base.iloc[0] * 100
        grp = data.FAO_GROUP.get(w["category"].iloc[0])
        fig = go.Figure()
        for i, cn in enumerate(base.columns):
            fig.add_scatter(x=base.index, y=base[cn], name=cn, line=dict(width=4 if cn == "Algeria" else 2, color=PALETTE[i % 6]))
        if grp:
            s = idx[idx["food_group"] == grp].set_index("observation_date")["index_value"]
            fig.add_scatter(x=s.index, y=s / s.iloc[0] * 100, name=f"International index ({grp})", line=dict(color=BROWN, dash="dash", width=3))
        fig.update_layout(title=f"{item}: price trend, base 100 = first month")
        st.plotly_chart(style(fig, 420), use_container_width=True)
    mk = obs[obs["commodity_name"] == item].groupby(["country_name", "market_name"], as_index=False)["price_usd_per_unit"].mean()
    mk["Gap vs country average (%)"] = (mk["price_usd_per_unit"] / mk.groupby("country_name")["price_usd_per_unit"].transform("mean") - 1) * 100
    mk["Gap vs all-country average (%)"] = (mk["price_usd_per_unit"] / mk["price_usd_per_unit"].mean() - 1) * 100
    mk = mk.rename(columns={"country_name": "Country", "market_name": "Market", "price_usd_per_unit": "Avg price (USD)"}).round(2)
    st.subheader("Market comparison"); st.dataframe(mk, hide_index=True, use_container_width=True)

# ------------------------------------------------------------------ 5 Affordability
else:
    st.title("Affordability indicators & decision support")
    default = ["Wheat flour", "Semolina", "Bread", "Milk", "Eggs", "Sugar", "Sunflower oil", "Potatoes", "Tomatoes", "Chicken", "Lentils"]
    items = st.multiselect("Reference basket (1 unit of each item)", sorted(m["commodity_name"].unique()), default=default)
    c = st.columns(3)
    country = c[0].selectbox("Country", sorted(m["country_name"].unique()))
    shock = c[1].slider("Price-shock threshold (12-month rise, %)", 2, 15, 5)
    c[2].caption("Level thresholds (illustrative): Red if basket rise > 8 % or shock ratio ≥ 40 %; Orange if > 4 % or ≥ 20 %.")
    if not items:
        st.info("Select at least one item."); st.stop()
    bk = data.basket_index(m, items)
    st.plotly_chart(style(px.line(bk, x="month_date", y="index", color="country_name", title="Reference basket cost index (base 100 = first month)", labels={"month_date": "", "index": "Index"}), 340), use_container_width=True)
    own = bk[bk["country_name"] == country].set_index("month_date")["avg_price_local"]
    press12 = (own.iloc[-1] / own.loc[last - pd.DateOffset(months=12)] - 1) * 100
    pressall = (own.iloc[-1] / own.iloc[0] - 1) * 100
    c12 = data.change_over(m[m["commodity_name"].isin(items)], 12)
    ratio = (c12[c12["country_name"] == country]["pct"] > shock).mean() * 100
    level = "red" if press12 > 8 or ratio >= 40 else "orange" if press12 > 4 or ratio >= 20 else "green"
    k = st.columns(3)
    card(k[0], "Food pressure proxy (12 months)", f"{press12:+.1f} %", f"cumulative since start: {pressall:+.1f} %", ORANGE)
    card(k[1], "Price-shock ratio", f"{ratio:.0f} %", f"basket items up more than {shock} % in 12 months", TOMATO)
    card(k[2], "Alert level", level.upper(), country, {"red": TOMATO, "orange": ORANGE, "green": OLIVE}[level])
    st.write("")
    L = st.columns(3)
    acts = [("green", OLIVE, "🟢 Green: stability", "Standard monitoring."), ("orange", ORANGE, "🟠 Orange: moderate", "Investigate the supply chain of the items that rise."),
            ("red", TOMATO, "🔴 Red: major alert", "Prioritise affordability support measures.")]
    for col, (key, colr, title, txt) in zip(L, acts):
        col.markdown(f'<div class="lvl {"on" if key == level else ""}" style="background:{colr}"><b>{title}</b><br>{txt}</div>', unsafe_allow_html=True)
    st.write("")
    st.markdown("""<div class="note"><b>Methodology and assumptions.</b> The basket is a proxy: one unit of each selected item (units differ: kg, liter, dozen), priced in the country's local currency
    and compared only within the same country. It is <b>not</b> a measure of household income, expenditure or real affordability: no survey data is available. Thresholds are illustrative choices.
    All data is synthetic.</div>""", unsafe_allow_html=True)