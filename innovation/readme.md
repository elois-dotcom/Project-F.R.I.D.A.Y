# Project F.R.I.D.A.Y. — Live Security Monitoring Dashboard (Phase VII Innovation)

- **Student Name:** MUTABOBA Elois
- **Student ID:** 20252sen241
- **Group:** B
- **Course:** INSY 8311 — Database Development with PL/SQL
- **PDB Name:** `b_20252sen241_elois_friday_db`
- **Schema:** `ELOIS_ADMIN`

## 1. What This Innovation Does
The **F.R.I.D.A.Y. Security Monitoring Dashboard** connects directly to the live Oracle Pluggable Database (`b_20252sen241_elois_friday_db`) to visualize authentication activity, highlight high-risk employees, inspect `DENIED` audit log events, and invoke Phase V/VI PL/SQL procedures in real time.

### Key Capabilities
- **Live KPI Telemetry:** Displays total logins, failed logins, flagged users exceeding the dynamic failure threshold, and logins originating outside expected East African countries.
- **Interactive Analytics:** Daily Success vs. Failed login trend line chart and country distribution bars filtered by date range and department.
- **PL/SQL Rule Enforcement (No Bypass):** Clicking **Run detection** calls `pkg_friday_security.run_batch_threat_scan` inside Oracle. The **Anomalies** tab also demonstrates `prc_safe_employee_search` (SQL injection protection via bind parameters) and live trigger enforcement (`INCIDENT_AUDITS` logging when restricted DML is blocked).
- **CSV Export:** Allows security analysts to download flagged user lists and filtered authentication logs.

## 2. Tools & Versions
- **Database:** Oracle Database XE (PDB `b_20252sen241_elois_friday_db`)
- **Language:** Python 3.10+
- **Web Framework:** Streamlit (`>=1.38.0`)
- **Oracle Driver:** `python-oracledb` (`>=2.4.0`, running in Thin mode—no separate Oracle Instant Client required)
- **Visualization & Data:** Plotly (`>=5.22.0`), Pandas (`>=2.2.0`), `python-dotenv` (`>=1.0.1`)

## 3. Folder Structure
```text
innovation/
├── README.md
├── app.py
├── requirements.txt
├── .env.example
├── .gitignore
└── screenshots/
    └── (Add your live screenshots showing PDB name & audit results here)
```

## 4. How to Connect & Run Locally

1. **Open a terminal inside the `innovation/` folder:**
   ```bash
   cd innovation
   ```

2. **Create and activate a virtual environment (recommended):**
   ```bash
   python -m venv .venv
   # On Linux / WSL / macOS:
   source .venv/bin/activate
   # On Windows PowerShell:
   .venv\Scripts\Activate.ps1
   ```

3. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

4. **Configure your database credentials safely:**
   Copy `.env.example` to `.env` and replace `<your_password>` with your `ELOIS_ADMIN` password:
   ```bash
   cp .env.example .env
   ```
   Contents of `.env`:
   ```env
   ORACLE_USER=ELOIS_ADMIN
   ORACLE_PASSWORD=MySecurePassword123
   ORACLE_DSN=localhost:1521/b_20252sen241_elois_friday_db
   ```
   *(Security note: `.env` is excluded by `.gitignore` so secrets are never pushed to GitHub.)*

5. **Start the live dashboard:**
   ```bash
   streamlit run app.py
   ```
   Open the local URL shown in the terminal (usually `http://localhost:8501`) and capture screenshots for `innovation/screenshots/`.
