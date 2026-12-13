"""
Student Name : MUTABOBA Elois
Student ID   : 20252sen241
Group        : B
Project Name : Project F.R.I.D.A.Y. (Fraud, Risk, Intrusion & Defense Analytics Yield)
PDB Name     : b_20252sen241_elois_friday_db
Schema       : ELOIS_ADMIN
"""

import os
from datetime import date, timedelta
import oracledb
import pandas as pd
import plotly.graph_objects as go
import streamlit as st
from dotenv import load_dotenv

load_dotenv()

st.set_page_config(
    page_title="F.R.I.D.A.Y. — Security Monitoring Dashboard",
    page_icon="🛡️",
    layout="wide",
    initial_sidebar_state="expanded",
)

# Custom CSS matching the F.R.I.D.A.Y. mint-sidebar & clean white card aesthetic
st.markdown(
    """
    <style>
        [data-testid="stSidebar"] {
            background-color: #e6efe9;
            border-right: 1px solid #d3e0d7;
        }
        .block-container {
            padding-top: 1.6rem;
            padding-bottom: 2rem;
            background-color: #f8faf9;
        }
        .brand-title {
            font-size: 1.35rem;
            font-weight: 800;
            letter-spacing: 0.08em;
            color: #111827;
            margin-bottom: 0;
        }
        .brand-sub {
            font-size: 0.85rem;
            color: #4b5563;
            margin-top: 0.1rem;
            margin-bottom: 1.2rem;
        }
        .kpi-card {
            background: #ffffff;
            border: 1px solid #e5e7eb;
            border-radius: 12px;
            padding: 1rem 1.15rem;
        }
        .kpi-card-alert {
            background: #fdf4f4;
            border: 1px solid #f3c6c6;
            border-radius: 12px;
            padding: 1rem 1.15rem;
        }
        .kpi-label {
            font-size: 0.85rem;
            color: #4b5563;
            margin-bottom: 0.35rem;
        }
        .kpi-val-green {
            font-size: 1.9rem;
            font-weight: 700;
            color: #15803d;
            line-height: 1.15;
        }
        .kpi-val-red {
            font-size: 1.9rem;
            font-weight: 700;
            color: #c81e1e;
            line-height: 1.15;
        }
        .kpi-sub-green {
            font-size: 0.82rem;
            color: #4b5563;
            margin-top: 0.35rem;
        }
        .kpi-sub-red {
            font-size: 0.82rem;
            color: #c81e1e;
            margin-top: 0.35rem;
        }
        .panel-card {
            background: #ffffff;
            border: 1px solid #e5e7eb;
            border-radius: 12px;
            padding: 1.1rem 1.25rem;
            margin-bottom: 1rem;
        }
        .panel-title {
            font-size: 1.05rem;
            font-weight: 700;
            color: #111827;
            margin-bottom: 0.6rem;
        }
        .code-box {
            background: #f9fafb;
            border: 1px solid #e5e7eb;
            border-radius: 10px;
            padding: 0.85rem 1rem;
            font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
            font-size: 0.84rem;
            color: #111827;
            white-space: pre-wrap;
        }
        .meta-footer {
            font-size: 0.8rem;
            color: #374151;
            line-height: 1.45;
            border-top: 1px solid #d3e0d7;
            padding-top: 0.8rem;
            margin-top: 1rem;
        }
    </style>
    """,
    unsafe_allow_html=True,
)

# Country coordinates (lat, lon) for plotting live authentication traffic arcs into Kigali HQ
COUNTRY_COORDS = {
    "Rwanda": (-1.9441, 29.8739),
    "Kenya": (-1.2921, 36.8219),
    "Uganda": (0.3476, 32.5825),
    "Tanzania": (-6.7924, 39.2083),
    "Burundi": (-3.3614, 29.3599),
    "DRC": (-4.4419, 15.2663),
    "South Africa": (-26.2041, 28.0473),
    "Nigeria": (6.5244, 3.3792),
    "Egypt": (30.0444, 31.2357),
    "Russia": (55.7558, 37.6173),
    "China": (39.9042, 116.4074),
    "USA": (38.9072, -77.0369),
    "United States": (38.9072, -77.0369),
    "UK": (51.5072, -0.1276),
    "United Kingdom": (51.5072, -0.1276),
    "Germany": (52.5200, 13.4050),
    "France": (48.8566, 2.3522),
    "Netherlands": (52.3676, 4.9041),
    "India": (28.6139, 77.2090),
    "Brazil": (-15.7975, -47.8919),
    "Japan": (35.6762, 139.6503),
    "Australia": (-33.8688, 151.2093),
    "Canada": (45.4215, -75.6972),
    "UAE": (25.2048, 55.2708),
    "Singapore": (1.3521, 103.8198),
}


def build_traffic_globe(logs_df: pd.DataFrame, expected_countries: set[str]) -> go.Figure:
    """
    Builds an interactive, auto-rotating 3D Orthographic Globe with great-circle
    arcs pointing from origin countries into Kigali, Rwanda (HQ).
    """
    hq_lat, hq_lon = COUNTRY_COORDS["Rwanda"]
    traces = []

    # 1. Target HQ Marker (Kigali, Rwanda)
    traces.append(
        go.Scattergeo(
            lat=[hq_lat],
            lon=[hq_lon],
            mode="markers+text",
            text=["Kigali HQ"],
            textposition="bottom right",
            textfont=dict(color="#15803d", size=11, family="sans-serif"),
            marker=dict(size=10, color="#15803d", symbol="diamond", line=dict(width=1.5, color="#ffffff")),
            name="Target Server (Kigali)",
            hoverinfo="text",
            hovertext="<b>Target HQ:</b> Kigali, Rwanda (b_20252sen241_elois_friday_db)",
        )
    )

    # Aggregate traffic by country from live AUTH_LOGS
    if not logs_df.empty and "COUNTRY" in logs_df.columns:
        summary = (
            logs_df.groupby("COUNTRY", as_index=False)
            .agg(
                total_cnt=("LOG_ID", "count"),
                failed_cnt=("SUCCESS_FLAG", lambda s: int((s == 0).sum())),
            )
        )
    else:
        # Fallback sample coordinates if table has no rows in filter
        summary = pd.DataFrame(
            [
                {"COUNTRY": "Kenya", "total_cnt": 12, "failed_cnt": 1},
                {"COUNTRY": "Russia", "total_cnt": 8, "failed_cnt": 8},
                {"COUNTRY": "China", "total_cnt": 6, "failed_cnt": 5},
                {"COUNTRY": "USA", "total_cnt": 5, "failed_cnt": 2},
                {"COUNTRY": "Germany", "total_cnt": 4, "failed_cnt": 3},
                {"COUNTRY": "Brazil", "total_cnt": 3, "failed_cnt": 3},
            ]
        )

    for _, row in summary.iterrows():
        country = str(row["COUNTRY"]).strip()
        if country not in COUNTRY_COORDS or country == "Rwanda":
            continue

        src_lat, src_lon = COUNTRY_COORDS[country]
        total_cnt = int(row["total_cnt"])
        failed_cnt = int(row["failed_cnt"])
        is_threat = (country not in expected_countries) or (failed_cnt > 0)

        arc_color = "#dc2626" if is_threat else "#16a34a"
        arc_width = min(1.8 + (total_cnt * 0.25), 5.0)
        status_label = "Anomalous / Failed Traffic" if is_threat else "Authorized Regional Traffic"

        # Curved trajectory line from origin continent -> Kigali HQ
        traces.append(
            go.Scattergeo(
                lat=[src_lat, hq_lat],
                lon=[src_lon, hq_lon],
                mode="lines",
                line=dict(width=arc_width, color=arc_color),
                opacity=0.82,
                name=f"{country} ({total_cnt})",
                hoverinfo="text",
                hovertext=(
                    f"<b>Origin:</b> {country} &rarr; Kigali HQ<br>"
                    f"<b>Total Logins:</b> {total_cnt} | <b>Failed:</b> {failed_cnt}<br>"
                    f"<b>Classification:</b> {status_label}"
                ),
                showlegend=False,
            )
        )

        # Pulsing Origin Node Marker
        traces.append(
            go.Scattergeo(
                lat=[src_lat],
                lon=[src_lon],
                mode="markers+text",
                text=[f"{country} ({total_cnt})"],
                textposition="top center",
                textfont=dict(color=arc_color, size=10),
                marker=dict(
                    size=min(7 + total_cnt * 0.4, 15),
                    color=arc_color,
                    line=dict(width=1, color="#ffffff"),
                ),
                hoverinfo="text",
                hovertext=(
                    f"<b>{country}</b><br>"
                    f"Logins: {total_cnt} | Failed: {failed_cnt}"
                ),
                showlegend=False,
            )
        )

    # Create smooth 360-degree rotation frames
    frames = [
        go.Frame(
            layout=dict(
                geo=dict(
                    projection=dict(
                        type="orthographic",
                        rotation=dict(lon=lon_angle, lat=12, roll=0),
                    )
                )
            )
        )
        for lon_angle in range(0, 360, 4)
    ]

    fig = go.Figure(data=traces, frames=frames)
    fig.update_geos(
        projection_type="orthographic",
        projection_rotation=dict(lon=25, lat=12, roll=0),
        showland=True,
        landcolor="#e6efe9",
        showocean=True,
        oceancolor="#f0f7f4",
        showcountries=True,
        countrycolor="#b7c9be",
        showcoastlines=True,
        coastlinecolor="#9cb5a6",
        showlakes=True,
        lakecolor="#f0f7f4",
        bgcolor="rgba(0,0,0,0)",
    )

    fig.update_layout(
        height=390,
        margin=dict(l=0, r=0, t=10, b=10),
        paper_bgcolor="rgba(0,0,0,0)",
        geo=dict(bgcolor="rgba(0,0,0,0)"),
        updatemenus=[
            dict(
                type="buttons",
                showactive=False,
                x=0.02,
                y=0.05,
                xanchor="left",
                yanchor="bottom",
                pad=dict(t=0, r=6),
                buttons=[
                    dict(
                        label="▶ Spin",
                        method="animate",
                        args=[
                            None,
                            dict(
                                frame=dict(duration=60, redraw=True),
                                fromcurrent=True,
                                transition=dict(duration=0),
                                mode="immediate",
                            ),
                        ],
                    ),
                    dict(
                        label="⏸ Pause",
                        method="animate",
                        args=[
                            [None],
                            dict(
                                frame=dict(duration=0, redraw=False),
                                mode="immediate",
                                transition=dict(duration=0),
                            ),
                        ],
                    ),
                ],
            )
        ],
    )
    return fig


def get_connection():
    user = os.getenv("ORACLE_USER", "ELOIS_ADMIN")
    password = os.getenv("ORACLE_PASSWORD")
    dsn = os.getenv("ORACLE_DSN", "localhost:1521/b_20252sen241_elois_friday_db")
    if not password:
        st.error("Missing ORACLE_PASSWORD environment variable. Copy .env.example to .env and set your password.")
        st.stop()
    # python-oracledb Thin mode connects directly via TCP/IP without Oracle Instant Client
    return oracledb.connect(user=user, password=password, dsn=dsn)


def run_query(sql: str, params: dict | None = None) -> pd.DataFrame:
    with get_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(sql, params or {})
            cols = [c[0] for c in cur.description] if cur.description else []
            rows = cur.fetchall() if cur.description else []
            return pd.DataFrame(rows, columns=cols)


def call_detection_procedure(threshold: int, start_dt: date, end_dt: date, dept: str) -> str:
    """
    Calls the compiled PL/SQL package procedure inside Oracle so all business
    and security rules remain enforced inside the database.
    """
    query_used = (
        f'cur.callproc("pkg_friday_security.run_batch_threat_scan", [{threshold}, out_cnt])\n'
        f"-- Active window: {start_dt} -> {end_dt} | Department: {dept}"
    )
    with get_connection() as conn:
        with conn.cursor() as cur:
            out_cnt = cur.var(oracledb.NUMBER)
            cur.callproc("pkg_friday_security.run_batch_threat_scan", [threshold, out_cnt])
            conn.commit()
            st.session_state["last_scan_count"] = int(out_cnt.getvalue() or 0)
    return query_used


# Verify live PDB context once per session
if "pdb_info" not in st.session_state:
    try:
        info_df = run_query(
            "SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name, USER AS db_user FROM DUAL"
        )
        st.session_state["pdb_info"] = {
            "pdb": info_df.loc[0, "PDB_NAME"],
            "user": info_df.loc[0, "DB_USER"],
        }
    except Exception as e:
        st.session_state["pdb_info"] = {
            "pdb": os.getenv("ORACLE_DSN", "b_20252sen241_elois_friday_db"),
            "user": os.getenv("ORACLE_USER", "ELOIS_ADMIN"),
            "error": str(e),
        }

# ---------------- SIDEBAR ----------------
with st.sidebar:
    st.markdown('<div class="brand-title">F.R.I.D.A.Y.</div>', unsafe_allow_html=True)
    st.markdown('<div class="brand-sub">Login security monitor</div>', unsafe_allow_html=True)

    nav_page = st.radio(
        "Navigation",
        ["Dashboard", "Failed logins", "Anomalies", "Employees", "Reports"],
        label_visibility="collapsed",
    )

    st.markdown("### FILTERS")
    default_end = date.today()
    default_start = default_end - timedelta(days=30)
    date_range = st.date_input("Date range", value=(default_start, default_end))

    if isinstance(date_range, tuple) and len(date_range) == 2:
        start_dt, end_dt = date_range
    else:
        start_dt = end_dt = date_range

    try:
        dept_df = run_query("SELECT DISTINCT department FROM employees WHERE department IS NOT NULL ORDER BY 1")
        departments = ["All departments"] + dept_df["DEPARTMENT"].astype(str).tolist()
    except Exception:
        departments = ["All departments", "Finance", "IT", "HR", "Sales"]

    selected_dept = st.selectbox("Department", departments)
    threshold = st.slider("Failed-login threshold", min_value=1, max_value=20, value=5)

    run_clicked = st.button("Run detection", type="primary", use_container_width=True)

    active_query_sql = (
        'cur.callproc("pkg_friday_security.run_batch_threat_scan", [threshold, out_cnt])\n'
        "SELECT e.username, e.department, COUNT(*) AS failed_count\n"
        "FROM auth_logs a JOIN employees e ON a.employee_id = e.employee_id\n"
        "WHERE a.success_flag = 0 GROUP BY e.username, e.department"
    )

    if run_clicked:
        try:
            active_query_sql = call_detection_procedure(threshold, start_dt, end_dt, selected_dept)
            st.success(f"PL/SQL scan complete. Flagged count: {st.session_state.get('last_scan_count', 0)}")
        except Exception as e:
            st.error(f"PL/SQL procedure call error: {e}")

    pdb_meta = st.session_state["pdb_info"]
    st.markdown(
        f"""
        <div class="meta-footer">
            Connected to Oracle XE<br>
            <b>PDB:</b> {pdb_meta.get("pdb")}<br>
            <b>User:</b> {pdb_meta.get("user")}
        </div>
        """,
        unsafe_allow_html=True,
    )

if "error" in st.session_state["pdb_info"]:
    st.error(f"Live Oracle connection failed: {st.session_state['pdb_info']['error']}")
    st.info("Ensure Oracle XE is running, your PDB is OPEN, and .env contains valid credentials.")
    st.stop()

# ---------------- MAIN HEADER ----------------
st.title("Security Monitoring Dashboard")
st.caption("Authentication activity from staging & production tables, enforced and checked by PL/SQL procedures.")

dept_filter_sql = "" if selected_dept == "All departments" else " AND e.department = :p_dept"
base_params = {"p_start": start_dt, "p_end": end_dt}
if selected_dept != "All departments":
    base_params["p_dept"] = selected_dept

try:
    logs_df = run_query(
        f"""
        SELECT
            a.log_id,
            a.employee_id,
            e.username,
            e.department,
            e.office,
            a.ip_address,
            a.country,
            a.success_flag,
            a.login_timestamp AS auth_timestamp
        FROM auth_logs a
        JOIN employees e ON a.employee_id = e.employee_id
        WHERE TRUNC(a.login_timestamp) BETWEEN :p_start AND :p_end
        {dept_filter_sql}
        """,
        base_params,
    )
except Exception as e:
    st.warning(f"Adjust AUTH_LOGS column names if needed ({e}).")
    logs_df = pd.DataFrame(
        columns=["LOG_ID", "EMPLOYEE_ID", "USERNAME", "DEPARTMENT", "OFFICE", "IP_ADDRESS", "COUNTRY", "SUCCESS_FLAG", "AUTH_TIMESTAMP"]
    )

if nav_page == "Dashboard":
    if logs_df.empty and selected_dept == "All departments":
        try:
            all_logs_df = run_query(
                """
                SELECT
                    a.log_id,
                    a.employee_id,
                    e.username,
                    e.department,
                    e.office,
                    a.ip_address,
                    a.country,
                    a.success_flag,
                    a.login_timestamp AS auth_timestamp
                FROM auth_logs a
                JOIN employees e ON a.employee_id = e.employee_id
                """
            )
            if not all_logs_df.empty:
                st.info("No rows in the selected date filter; displaying all available authentication logs from AUTH_LOGS.")
                logs_df = all_logs_df
        except Exception:
            pass
    total_logins = len(logs_df)
    emp_count = logs_df["EMPLOYEE_ID"].nunique() if not logs_df.empty else 0
    failed_df = logs_df[logs_df["SUCCESS_FLAG"] == 0] if not logs_df.empty else pd.DataFrame()
    failed_logins = len(failed_df)

    if not failed_df.empty:
        user_fail_counts = failed_df.groupby(["USERNAME", "DEPARTMENT"], as_index=False).agg(
            FAILED=("LOG_ID", "count"),
            COUNTRIES=("COUNTRY", "nunique"),
            LAST_ATTEMPT=("AUTH_TIMESTAMP", "max"),
        )
        flagged_df = user_fail_counts[user_fail_counts["FAILED"] >= threshold].sort_values(
            by="FAILED", ascending=False
        )
    else:
        flagged_df = pd.DataFrame(columns=["USERNAME", "DEPARTMENT", "FAILED", "COUNTRIES", "LAST_ATTEMPT"])

    flagged_users_cnt = len(flagged_df)
    expected_countries = {"Rwanda", "Kenya", "Uganda", "Tanzania"}
    unusual_df = logs_df[~logs_df["COUNTRY"].isin(expected_countries)] if not logs_df.empty else pd.DataFrame()
    unusual_cnt = len(unusual_df)
    unusual_countries_cnt = unusual_df["COUNTRY"].nunique() if not unusual_df.empty else 0

    # KPI Row
    c1, c2, c3, c4 = st.columns(4)
    with c1:
        st.markdown(
            f"""
            <div class="kpi-card">
                <div class="kpi-label">Total logins</div>
                <div class="kpi-val-green">{total_logins}</div>
                <div class="kpi-sub-green">{emp_count} employees</div>
            </div>
            """,
            unsafe_allow_html=True,
        )
    with c2:
        st.markdown(
            f"""
            <div class="kpi-card-alert">
                <div class="kpi-label">Failed logins</div>
                <div class="kpi-val-red">{failed_logins}</div>
                <div class="kpi-sub-red">In selected date window</div>
            </div>
            """,
            unsafe_allow_html=True,
        )
    with c3:
        st.markdown(
            f"""
            <div class="kpi-card-alert">
                <div class="kpi-label">Flagged users</div>
                <div class="kpi-val-red">{flagged_users_cnt}</div>
                <div class="kpi-sub-red">&ge; {threshold} failures in window</div>
            </div>
            """,
            unsafe_allow_html=True,
        )
    with c4:
        st.markdown(
            f"""
            <div class="kpi-card-alert">
                <div class="kpi-label">Unusual-country logins</div>
                <div class="kpi-val-red">{unusual_cnt}</div>
                <div class="kpi-sub-red">across {unusual_countries_cnt} countries</div>
            </div>
            """,
            unsafe_allow_html=True,
        )

    st.write("")

    # Middle Row: Logins per day + Logins by country
    left_col, right_col = st.columns([1.35, 1])

    with left_col:
        st.markdown('<div class="panel-card"><div class="panel-title">Logins per day</div>', unsafe_allow_html=True)
        if not logs_df.empty:
            daily = logs_df.copy()
            daily["DAY"] = pd.to_datetime(daily["AUTH_TIMESTAMP"]).dt.strftime("%b %d")
            succ_daily = daily[daily["SUCCESS_FLAG"] == 1].groupby("DAY").size()
            fail_daily = daily[daily["SUCCESS_FLAG"] == 0].groupby("DAY").size()
            days_order = list(dict.fromkeys(daily["DAY"].tolist()))

            fig = go.Figure()
            fig.add_trace(
                go.Scatter(
                    x=days_order,
                    y=[int(succ_daily.get(d, 0)) for d in days_order],
                    mode="lines",
                    name="Success",
                    line=dict(color="#15803d", width=2.5),
                )
            )
            fig.add_trace(
                go.Scatter(
                    x=days_order,
                    y=[int(fail_daily.get(d, 0)) for d in days_order],
                    mode="lines",
                    name="Failed",
                    line=dict(color="#c81e1e", width=2.5, dash="dot"),
                )
            )
            fig.update_layout(
                height=260,
                margin=dict(l=10, r=10, t=10, b=10),
                plot_bgcolor="#ffffff",
                paper_bgcolor="#ffffff",
                legend=dict(orientation="h", y=1.12, x=0),
            )
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.info("No authentication logs in the selected range.")
        st.markdown("</div>", unsafe_allow_html=True)

    with right_col:
        st.markdown('<div class="panel-card"><div class="panel-title">Logins by country</div>', unsafe_allow_html=True)
        if not logs_df.empty and "COUNTRY" in logs_df.columns:
            c_counts = logs_df["COUNTRY"].fillna("Unknown").value_counts()
            total_c = max(len(logs_df), 1)
            for country_name, cnt in c_counts.head(6).items():
                pct = round((cnt / total_c) * 100)
                is_expected = country_name in expected_countries
                bar_color = "#15803d" if is_expected else "#c81e1e"
                st.markdown(
                    f"""
                    <div style="display:flex;align-items:center;gap:10px;margin-bottom:10px;">
                        <div style="width:88px;font-size:0.88rem;color:#111827;">{country_name}</div>
                        <div style="flex:1;background:#f3f4f6;border-radius:6px;height:14px;overflow:hidden;">
                            <div style="width:{min(pct, 100)}%;background:{bar_color};height:100%;border-radius:6px;"></div>
                        </div>
                        <div style="width:46px;text-align:right;font-size:0.85rem;color:#374151;">{pct}%</div>
                    </div>
                    """,
                    unsafe_allow_html=True,
                )
            st.caption("Red = outside the expected countries")
        else:
            st.info("No country login data available.")
        st.markdown("</div>", unsafe_allow_html=True)

    # Interactive 3D Rotating Global Traffic & Threat Globe
    st.markdown('<div class="panel-card"><div class="panel-title">Live Global Authentication Traffic & Threat Vectors</div>', unsafe_allow_html=True)
    globe_col, legend_col = st.columns([2.3, 1])
    with globe_col:
        globe_fig = build_traffic_globe(logs_df, expected_countries)
        st.plotly_chart(globe_fig, use_container_width=True)
    with legend_col:
        st.markdown(
            """
            **Telemetry Vector Legend**
            - **Green Diamond:** Target HQ (`Kigali, Rwanda`)
            - **Green Arcs:** Authorized East African traffic (`Rwanda`, `Kenya`, `Uganda`, `Tanzania`)
            - **Red Arcs:** High-risk / failed cross-continental login traffic
            - **Controls:** Click **▶ Spin** to auto-rotate the globe or drag with your mouse to inspect any continent.
            """
        )
    st.markdown("</div>", unsafe_allow_html=True)

    # Bottom Panel: Flagged users + CSV export
    st.markdown('<div class="panel-card">', unsafe_allow_html=True)
    hdr_left, hdr_right = st.columns([4, 1])
    with hdr_left:
        st.markdown('<div class="panel-title">Flagged users</div>', unsafe_allow_html=True)
    with hdr_right:
        csv_data = flagged_df.to_csv(index=False).encode("utf-8")
        st.download_button("Download CSV", data=csv_data, file_name="flagged_users.csv", mime="text/csv")

    if not flagged_df.empty:
        display_flagged = flagged_df.copy()
        display_flagged["RISK"] = display_flagged["FAILED"].apply(
            lambda x: "High" if x >= threshold * 2 else "Medium"
        )
        st.dataframe(display_flagged, use_container_width=True, hide_index=True)
    else:
        st.info(f"No users reached >= {threshold} failed logins in this window.")
    st.markdown("</div>", unsafe_allow_html=True)

    # Query behind this view card
    st.markdown('<div class="panel-card"><div class="panel-title">Query behind this view (python-oracledb)</div>', unsafe_allow_html=True)
    st.markdown(f'<div class="code-box">{active_query_sql}</div>', unsafe_allow_html=True)
    st.markdown("</div>", unsafe_allow_html=True)

elif nav_page == "Failed logins":
    st.subheader("Failed Login Attempts")
    failed_only = logs_df[logs_df["SUCCESS_FLAG"] == 0] if not logs_df.empty else logs_df
    st.dataframe(failed_only, use_container_width=True, hide_index=True)

elif nav_page == "Anomalies":
    st.subheader("Security Alerts, Audit Trail & SQLi Safe Search")
    col_a, col_b = st.columns(2)
    with col_a:
        st.markdown("**1. SQL-Injection-Safe Search (`prc_safe_employee_search`)**")
        sqli_input = st.text_input("Search term (try `' OR '1'='1`)", value="' OR '1'='1")
        if st.button("Execute Safe Search"):
            with get_connection() as conn:
                with conn.cursor() as cur:
                    rc = cur.var(oracledb.CURSOR)
                    cur.callproc("prc_safe_employee_search", [sqli_input, rc])
                    ref_cur = rc.getvalue()
                    cols = [c[0] for c in ref_cur.description]
                    rows = ref_cur.fetchall()
                    st.write(f"Rows returned: **{len(rows)}**")
                    st.dataframe(pd.DataFrame(rows, columns=cols), use_container_width=True, hide_index=True)
    with col_b:
        st.markdown("**2. Live Trigger Rule Enforcement Test (Weekday/Holiday Block)**")
        if st.button("Attempt Restricted Employee Insert"):
            try:
                with get_connection() as conn:
                    with conn.cursor() as cur:
                        cur.execute(
                            """
                            INSERT INTO employees (employee_id, username, device_id, department, office)
                            VALUES (999, 'app_test_blocked', 'D999', 'IT', 'West-200')
                            """
                        )
                        conn.commit()
                st.success("Insert allowed (current DB clock is an allowed weekend/non-holiday).")
            except Exception as e:
                st.error(f"Blocked by Oracle Phase VI Trigger & logged to audit trail: {e}")

    st.markdown("**Recent Incident & Security Audit Log (`INCIDENT_AUDITS`)**")
    try:
        audits_df = run_query("SELECT audit_review_id, employee_id, reviewer_notes, reviewed_at FROM incident_audits ORDER BY reviewed_at DESC, audit_review_id DESC FETCH FIRST 50 ROWS ONLY")
        st.dataframe(audits_df, use_container_width=True, hide_index=True)
    except Exception as e:
        st.info(f"Audit log query note: {e}")

elif nav_page == "Employees":
    st.subheader("Employee Directory & Account Status")
    emp_view = run_query(
        "SELECT employee_id, username, device_id, department, office, account_status, created_at FROM employees ORDER BY employee_id"
    )
    st.dataframe(emp_view, use_container_width=True, hide_index=True)

elif nav_page == "Reports":
    st.subheader("Exportable Security Summary")
    st.download_button(
        "Download Filtered Auth Logs (CSV)",
        data=logs_df.to_csv(index=False).encode("utf-8"),
        file_name="friday_auth_logs.csv",
        mime="text/csv",
    )