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
from sqlalchemy import create_engine, text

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

st.markdown("""
<div class="hero">
<h1>PLACE LAURIER</h1>
<h3>Investment Intelligence Dashboard</h3>
<p>Marché Nordique Capital | Investment Due Diligence |
2024–2025</p>
</div>
""", unsafe_allow_html=True)

# AI-generated aggregate-only dashboard migration.
@st.cache_resource
def connection():
    return create_engine(os.environ["DATABASE_URL"], pool_pre_ping=True)

@st.cache_data(ttl=300, show_spinner="Loading aggregate results…")
def report(dim, val):
    with connection().connect() as conn:
        if conn.execute(text("SELECT current_user")).scalar() != "laurier_dashboard":
            raise RuntimeError("Restricted role required")
        return conn.execute(text("SELECT laurier_analytics.dashboard_report(:d,:v)"), {"d":dim,"v":val}).scalar()

try:
    full = report("All", "All")
    st.sidebar.title("Analysis controls")
    def reset():
        st.session_state["dimension"] = "All"
    st.sidebar.button("Reset all filters", on_click=reset)
    dim = st.sidebar.selectbox("Filter by", ["All","Region","Channel","Year"], key="dimension")
    val = "All" if dim == "All" else st.sidebar.selectbox(dim, sorted({r["value"] for r in full["options"] if r["dimension"]==dim and r["value"] is not None}), key="value_"+dim)
    data = full if dim == "All" else report(dim,val)
except Exception:
    st.error("Aggregate database connection unavailable.")
    st.stop()
if not data:
    st.warning("No reportable data for this selection.")
    st.stop()
st.sidebar.caption("One filter dimension at a time. Small groups are suppressed; totals may differ.")
def frame(key):
    return pd.DataFrame(data[key])
def one(key):
    return data[key][0] if data[key] else {}
def fmt(v, pattern):
    return format(v,pattern) if v is not None else "Suppressed / unavailable"
def metric(col,label,key,field,pattern, prefix="",suffix=""):
    v=one(key).get(field)
    if field == "gmv" and v is not None:
        col.metric(label, f"${v/1e6:.2f}M")
    else:
        col.metric(label, prefix+fmt(v,pattern)+suffix if v is not None else fmt(v,pattern))
def chart(key,index,field,color,kind="bar",horizontal=False):
    f=frame(key)
    if f.empty:
        st.caption("No reportable groups.")
        return
    series=f.set_index(index)[field]
    if kind=="area": st.area_chart(series,color=color)
    else: st.bar_chart(series,color=color,horizontal=horizontal)
k=st.columns(5)
for col,label,field,pattern,prefix,suffix in zip(k,["Gross Merchandise Value","Valid Sales Orders","Average Order Value","On-Time Delivery","Average Review"],["gmv","valid_sales","aov","ontime","review"],[",.2f",",d",",.2f",".1f",".2f"],["$","","$","",""],["","","","%","/5"]):
    metric(col,label,"kpi",field,pattern,prefix,suffix)
st.divider()
overview, customers, sellers, logistics, payments, risk, strategy = st.tabs(["Executive Overview","Customer Intelligence","Seller Intelligence","Logistics & Quality","Payments & BNPL","Investment Risks","Strategic Recommendations"])
with overview:
    st.subheader("Marketplace Growth")
    a,b=st.columns(2)
    with a:
        st.markdown("#### Monthly GMV")
        chart("monthly","month","gmv","#22d3ee","area")
    with b:
        st.markdown("#### Monthly sales volume")
        chart("monthly","month","sales_orders","#818cf8")
    st.markdown("#### Regional GMV")
    chart("region","region","gmv","#34d399",horizontal=True)
with customers:
    st.subheader("Customer Intelligence")
    a,b,c=st.columns(3)
    metric(a,"Active Buyers","customer","active_buyers",",d")
    metric(b,"Repeat Buyers","customer","repeat_rate",".1f",suffix="%")
    metric(c,"Repeat Buyers GMV","customer","repeat_gmv_share",".1f",suffix="%")
    st.markdown("#### Average order value by channel")
    chart("channel","channel","aov","#38bdf8")
    st.markdown("#### Active buyers by region")
    chart("region","region","active_buyers","#a78bfa",horizontal=True)
with sellers:
    st.subheader("Seller Performance & Concentration")
    f=frame("seller")
    if not f.empty:
        g=f.set_index("seller_id")["gmv"].sort_values(ascending=False)
        total=g.sum()
        a,b,c=st.columns(3)
        a.metric("Reportable sellers",len(g))
        b.metric("Top 10 share of reportable GMV",f"{100*g.head(10).sum()/total:.1f}%" if total else "N/A")
        c.metric("Reportable seller GMV",f"${total:,.2f}")
        st.bar_chart(g.head(10),horizontal=True,color="#34d399")
        if total: st.line_chart((g.cumsum()/total*100).reset_index(drop=True),color="#22d3ee")
    st.caption("Only sellers with at least 10 distinct buyers are included.")
with logistics:
    st.subheader("Delivery Performance & Satisfaction")
    a,b=st.columns(2)
    with a:
        st.markdown("#### Late delivery rate (%)")
        chart("late","region","late_pct","#fb923c",horizontal=True)
    with b:
        st.markdown("#### Review scores: on time vs late")
        f=frame("reviews")
        if not f.empty:
            r=f.pivot(index="review_score",columns="is_late",values="review_count").rename(columns={False:"On time",True:"Late"})
            st.bar_chart(r.div(r.sum()),stack=False)
    st.markdown("#### Fulfilment performance by region")
    st.dataframe(frame("fulfillment"))
    st.info("Compare fulfilment methods within regions to avoid misleading aggregate comparisons (Simpson's paradox).")
with payments:
    st.subheader("Payment Intelligence")
    a,b,c=st.columns(3)
    a.metric("Reportable payment methods",len(data["methods"]))
    metric(b,"Recorded Payments","payment","recorded_payments",",.2f","$")
    metric(c,"Orders Without Payment","payment","missing",",d")
    a,b=st.columns(2)
    with a:
        st.markdown("#### Orders by payment method")
        chart("methods","payment_type","orders","#818cf8")
    with b:
        st.markdown("#### Recorded payment value")
        chart("methods","payment_type","payment_value","#22d3ee")
    st.caption("Orders may appear in multiple payment categories.")
    st.markdown("#### BNPL eligibility analysis")
    st.dataframe(frame("bnpl"))
    chart("bnpl","method","aov","#a78bfa")
    st.info("The $150 threshold is an eligibility proxy, not evidence of causation.")
with risk:
    st.subheader("Investment Risk Monitor")
    a,b,c=st.columns(3)
    metric(a,"Failed Orders","risk","failed_orders",",d")
    metric(b,"Failure Rate","risk","failure_rate",".2f",suffix="%")
    metric(c,"Basket Value at Risk","risk","value_at_risk",",.0f","$")
    st.caption("Known failed-order basket value is not confirmed lost revenue.")
    st.markdown("#### Order status distribution")
    chart("status","order_status","orders","#f59e0b")
    st.markdown("#### Approval delay and failure risk")
    chart("approval","approval_group","failure_rate","#fb7185")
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
