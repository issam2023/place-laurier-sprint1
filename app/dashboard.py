"""
Streamlit dashboard starter — Place Laurier due diligence (stretch goal).

Run locally:   streamlit run app/dashboard.py
Reads the raw tables through src.data_access (Neon if DATABASE_URL is set, else CSV),
applies the minimum cleaning, and shows five board-level views. Extend it with your own.
"""
from __future__ import annotations

import sys
import os
import hmac
from pathlib import Path

import numpy as np
import pandas as pd
import streamlit as st

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from src.data_access import load_tables  # noqa: E402

st.set_page_config(page_title="Place Laurier — due diligence", layout="wide")

# AI-assisted dashboard access control
password = os.environ.get("DASHBOARD_PASSWORD")

if not password:
    st.error("Dashboard access is not configured.")
    st.stop()

if not st.session_state.get("authenticated", False):
    st.title("Place Laurier — Secure Access")
    with st.form("login"):
        entered = st.text_input("Password", type="password")
        if st.form_submit_button("Sign in"):
            if hmac.compare_digest(entered.encode(), password.encode()):
                st.session_state["authenticated"] = True
                st.rerun()
            else:
                st.error("Incorrect password.")
    st.stop()



@st.cache_resource(show_spinner="Loading tables…")
def build_facts():
    T = load_tables()
    o = T["orders"].drop_duplicates(); it = T["order_items"].drop_duplicates(); c = T["customers"]; p = T["products"]; r = T["reviews"].drop_duplicates()
    it = it[(it["quantity"] > 0)].copy(); it["freight_value"] = it["freight_value"].abs()
    it = it.merge(p[["product_id", "list_price"]], on="product_id", how="left")
    it.loc[it["unit_price"] >= 99999, "unit_price"] = it["list_price"]
    it["line"] = it["unit_price"] * it["quantity"]
    agg = it.groupby("order_id").agg(items_value=("line", "sum"), freight=("freight_value", "sum"))
    agg["order_value"] = agg["items_value"] + agg["freight"]
    rev = r.sort_values("review_ts").groupby("order_id")["review_score"].last()
    F = o.merge(c[["customer_id", "region"]], on="customer_id").merge(agg, on="order_id", how="left").merge(rev, on="order_id", how="left")
    bad = F["delivered_ts"].notna() & F["shipped_ts"].notna() & (F["delivered_ts"] < F["shipped_ts"]); F.loc[bad, "delivered_ts"] = pd.NaT
    F["is_sale"] = ~F["order_status"].isin(["canceled", "unavailable"])
    F["month"] = F["order_purchase_ts"].dt.to_period("M").dt.to_timestamp()
    F["delivery_days"] = (F["delivered_ts"] - F["order_purchase_ts"]).dt.total_seconds() / 86400
    F["is_late"] = F["delivered_ts"].dt.normalize() > F["estimated_delivery_date"]
    items = it[["order_id", "seller_id"]].copy()
    items["line_value"] = it["line"] + it["freight_value"]
    pay = T["payments"].drop_duplicates()[
        ["order_id", "payment_type", "payment_value"]
    ].copy()
    return F, items, pay



# AI-assisted dashboard design and interactive analysis.

st.markdown("""
<style>
.stApp {
    background-color: #0b1220;
    color: #e2e8f0;
}
[data-testid="stSidebar"] {
    background-color: #111c30;
}
[data-testid="stMetric"] {
    background: linear-gradient(135deg, #172554, #164e63);
    border: 1px solid #2563eb;
    border-radius: 16px;
    padding: 20px;
}
[data-testid="stMetricValue"] {
    color: #67e8f9;
}
h1, h2, h3 {
    color: #e2e8f0;
}
.hero {
    background: linear-gradient(120deg, #1e3a8a, #0f766e);
    padding: 30px;
    border-radius: 18px;
    margin-bottom: 24px;
}
.hero h1 {
    color: white;
    margin: 0;
}
.hero p {
    color: #cffafe;
}
</style>
""", unsafe_allow_html=True)

F, items, pay = build_facts()

st.markdown("""
<div class="hero">
<h1>PLACE LAURIER</h1>
<h3>Investment Intelligence Dashboard</h3>
<p>Marché Nordique Capital | Investment Due Diligence |
2024–2025</p>
</div>
""", unsafe_allow_html=True)

# AI-assisted filter controls
def reset_filters():
    st.session_state["region_filter"] = []
    st.session_state["channel_filter"] = []
    st.session_state["year_filter"] = [2024, 2025]

st.sidebar.title("Analysis controls")
st.sidebar.button(
    "Reset all filters",
    on_click=reset_filters,
    width="stretch"
)
st.sidebar.caption("Filter the marketplace performance")

regions = st.sidebar.multiselect(
    "Regions", sorted(F["region"].dropna().unique()), key="region_filter"
)

channels = st.sidebar.multiselect(
    "Sales channels", sorted(F["channel"].dropna().unique()), key="channel_filter"
)

years = st.sidebar.multiselect(
    "Years", [2024, 2025], default=[2024, 2025], key="year_filter"
)

X = F

if regions:
    X = X[X["region"].isin(regions)]
if channels:
    X = X[X["channel"].isin(channels)]

X = X[X["order_purchase_ts"].dt.year.isin(years)]

S = X[X["is_sale"] & X["order_value"].notna()]
D = X[
    X["is_sale"]
    & X["delivered_ts"].notna()
    & X["estimated_delivery_date"].notna()
    & X["delivery_days"].notna()
]

if X.empty:
    st.warning("No orders match the selected filters.")
    st.stop()

gmv = S["order_value"].sum()
ontime = 100 * (1 - D["is_late"].mean())

k1, k2, k3, k4, k5 = st.columns(5)

k1.metric("Gross Merchandise Value", f"${gmv/1e6:.2f}M")
k2.metric("Valid Sales Orders", f"{len(S):,}")
k3.metric("Average Order Value", f"${S['order_value'].mean():,.2f}")
k4.metric("On-Time Delivery", f"{ontime:.1f}%")
k5.metric("Average Review", f"{D['review_score'].mean():.2f}/5")

st.divider()

overview, customers, sellers, logistics, payments, risk, strategy = st.tabs([
    "Executive Overview",
    "Customer Intelligence",
    "Seller Intelligence",
    "Logistics & Quality",
    "Payments & BNPL",
    "Investment Risks",
    "Strategic Recommendations"
])

with overview:
    st.subheader("Marketplace Growth")

    a, b = st.columns(2)

    with a:
        st.markdown("#### Monthly GMV")
        st.area_chart(
            S.groupby("month")["order_value"].sum(),
            color="#22d3ee"
        )

    with b:
        st.markdown("#### Monthly sales volume")
        st.bar_chart(
            S.groupby("month").size(),
            color="#818cf8"
        )

    st.markdown("#### Regional GMV")
    st.bar_chart(
        S.groupby("region")["order_value"].sum().sort_values(
            ascending=False
        ),
        color="#34d399",
        horizontal=True
    )

with customers:
    st.subheader("Customer Intelligence")

    cnt = S.groupby("customer_id").size()
    repeat = cnt[cnt > 1].index

    repeat_rate = 100 * (cnt > 1).mean()
    repeat_gmv = (
        100 * S[S["customer_id"].isin(repeat)]["order_value"].sum()
        / gmv if gmv else 0
    )

    a, b, c = st.columns(3)
    a.metric("Active Buyers", f"{len(cnt):,}")
    b.metric("Repeat Buyers", f"{repeat_rate:.1f}%")
    c.metric("Repeat Buyers GMV", f"{repeat_gmv:.1f}%")

    st.markdown("#### Average order value by channel")
    st.bar_chart(
        S.groupby("channel")["order_value"].mean(),
        color="#38bdf8"
    )

    st.markdown("#### Active buyers by region")
    st.bar_chart(
        S.groupby("region")["customer_id"].nunique(),
        color="#a78bfa",
        horizontal=True
    )

with logistics:
    st.subheader("Delivery Performance & Satisfaction")

    a, b = st.columns(2)

    with a:
        st.markdown("#### Late delivery rate (%)")
        st.bar_chart(
            D.groupby("region")["is_late"].mean() * 100,
            color="#fb923c",
            horizontal=True
        )

    with b:
        st.markdown("#### Review scores: on time vs late")
        reviews = pd.crosstab(
            D["review_score"],
            D["is_late"],
            normalize="columns"
        ).rename(columns={False: "On time", True: "Late"})

        st.bar_chart(reviews, stack=False)

    st.markdown("#### Fulfilment performance by region")
    st.dataframe(
        D.groupby(["region", "fulfillment"])["delivery_days"]
        .mean().unstack().round(2),
        width="stretch"
    )

    st.info(
        "Compare fulfilment methods within regions to avoid "
        "misleading aggregate comparisons (Simpson's paradox)."
    )

with risk:
    st.subheader("Investment Risk Monitor")

    failed = X[~X["is_sale"]]
    failed_rate = 100 * len(failed) / len(X)
    value_at_risk = failed["order_value"].sum()

    a, b, c = st.columns(3)
    a.metric("Failed Orders", f"{len(failed):,}")
    b.metric("Failure Rate", f"{failed_rate:.2f}%")
    c.metric("Basket Value at Risk", f"${value_at_risk:,.0f}")

    st.caption(
        "Known failed-order basket value is not confirmed lost revenue."
    )

    st.markdown("#### Order status distribution")
    st.bar_chart(
        X["order_status"].value_counts(),
        color="#f59e0b"
    )

    st.markdown("#### Approval delay and failure risk")

    approval = (
        X["order_approved_ts"] - X["order_purchase_ts"]
    ).dt.total_seconds() / 3600

    R = X.assign(
        approval_group=np.select(
            [approval.isna(), approval > 48],
            ["Unknown", "Over 48 hours"],
            default="48 hours or less"
        ),
        failed=~X["is_sale"]
    )

    st.bar_chart(
        R.groupby("approval_group")["failed"].mean() * 100,
        color="#fb7185"
    )


# AI-assisted seller and payment analytics
with sellers:
    st.subheader("Seller Performance & Concentration")

    I = items[items["order_id"].isin(S["order_id"])]

    seller_gmv = (
        I.groupby("seller_id")["line_value"]
        .sum().sort_values(ascending=False)
    )

    total = seller_gmv.sum()
    concentration = (
        100 * seller_gmv.head(10).sum() / total
        if total else 0
    )

    a, b, c = st.columns(3)
    a.metric("Active Sellers", f"{len(seller_gmv):,}")
    b.metric("Top 10 GMV Share", f"{concentration:.1f}%")
    c.metric("Seller GMV", f"${total/1e6:.2f}M")

    st.markdown("#### Top 10 sellers by GMV")
    st.bar_chart(
        seller_gmv.head(10),
        horizontal=True,
        color="#34d399"
    )

    st.markdown("#### Seller concentration")
    if total > 0:
        cumulative = (
            seller_gmv.cumsum() / total * 100
        ).reset_index(drop=True)
        cumulative.index += 1
        st.line_chart(cumulative, color="#22d3ee")

    st.caption(
        "GMV attributed to individual seller item lines. "
        "Seller identifiers are pseudonymous."
    )

with payments:
    st.subheader("Payment Intelligence")

    P = pay[pay["order_id"].isin(S["order_id"])]

    methods = P.groupby("payment_type").agg(
        orders=("order_id", "nunique"),
        payment_value=("payment_value", "sum")
    )

    a, b, c = st.columns(3)
    a.metric("Payment Methods", len(methods))
    b.metric("Recorded Payments",
             f"${P['payment_value'].sum()/1e6:.2f}M")
    c.metric("Orders Without Payment",
             f"{(~S['order_id'].isin(P['order_id'])).sum():,}")

    a, b = st.columns(2)

    with a:
        st.markdown("#### Orders by payment method")
        st.bar_chart(methods["orders"], color="#818cf8")

    with b:
        st.markdown("#### Recorded payment value")
        st.bar_chart(
            methods["payment_value"], color="#22d3ee"
        )

    st.caption(
        "Orders using multiple payment methods may appear "
        "in more than one payment category."
    )

    st.markdown("#### BNPL eligibility analysis")

    primary = (
        P.sort_values("payment_value", ascending=False)
        .drop_duplicates("order_id")
        .set_index("order_id")["payment_type"]
    )

    eligible = S.loc[
        S["order_value"] >= 150,
        ["order_id", "order_value"]
    ].copy()

    eligible["payment_type"] = eligible["order_id"].map(primary)
    eligible = eligible.dropna(subset=["payment_type"])

    eligible["BNPL"] = np.where(
        eligible["payment_type"].eq("paiement_en_4"),
        "BNPL", "Other payment"
    )

    comparison = eligible.groupby("BNPL").agg(
        orders=("order_id", "nunique"),
        AOV=("order_value", "mean")
    )

    st.dataframe(comparison.round(2))

    st.bar_chart(comparison["AOV"], color="#a78bfa")

    st.info(
        "The $150 threshold is an eligibility proxy. "
        "Observed differences do not establish a causal BNPL effect."
    )


with strategy:
    st.subheader("Investment Committee Recommendations")
    st.caption("Full-dataset recommendations; not recalculated by filters.")

    st.warning(
        "Conditional investment consideration — further financial "
        "and operational due diligence required."
    )

    recommendations = [
        ("Regional delivery promises", "Adapt delivery targets to geography."),
        ("Approval delays", "Investigate orders awaiting approval over 48 hours."),
        ("Seller performance", "Monitor seller service-level deterioration."),
        ("Customer retention", "Improve repeat purchases and loyalty."),
        ("Promotion efficiency", "Measure acquisition cost and retention."),
        ("Freight economics", "Review categories with high freight ratios."),
        ("Product quality", "Investigate furniture satisfaction and returns."),
        ("Financial reconciliation", "Resolve missing payments and validate margins.")
    ]

    for i, (title, description) in enumerate(recommendations, 1):
        with st.expander(f"{i}. {title}", expanded=True):
            st.write(description)

st.divider()
st.caption(
    "Abdelhafid Masmi | Vanier College | 420-977-VA | "
    "Sprint 1 — Data Analyst | AI-assisted implementation | "
    "Aggregate reporting only"
)
