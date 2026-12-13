# Project F.R.I.D.A.Y.
### In-Database SIEM & Identity Threat Detection Engine
![FRIDAY business process diagram](image/Banner.png)

*Dynamic risk scoring and automated account quarantine, modeled on the Equity Bank Rwanda fraud of February 2026*

![Oracle](https://img.shields.io/badge/Oracle-Database-F80000?logo=oracle&logoColor=white)
![PL/SQL](https://img.shields.io/badge/PL%2FSQL-Package%20%7C%20Triggers%20%7C%20Scheduler-blue)
![Streamlit](https://img.shields.io/badge/Dashboard-Streamlit%20%7C%20Plotly-FF4B4B?logo=streamlit&logoColor=white)
![Normalization](https://img.shields.io/badge/Schema-3NF-green)
![License](https://img.shields.io/badge/Data%20License-MIT-lightgrey)
![Status](https://img.shields.io/badge/Status-Phase%20VII%20Complete-brightgreen)

| | |
|---|---|
| **Student** | MUTABOBA Elois |
| **Student ID** | 20252SEN241 |
| **Course** | INSY 8311 – Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **Project Title** | `Project-F.R.I.D.A.Y` |
| **PDB Name** | `B_20252SEN241_ELOIS_FRIDAY_DB` |
| **Schema** | `ELOIS_ADMIN` |

---

## Table of Contents
1. [Problem Statement](#problem-statement)
2. [Objectives](#objectives)
3. [System Overview & 8-Stage Data Pipeline](#system-overview--8-stage-data-pipeline)
4. [Data Source](#data-source)
5. [Innovation: Dynamic Risk-Scoring & Automated Quarantine](#innovation-dynamic-risk-scoring-engine--automated-account-quarantine)
6. [Database Design](#database-design)
7. [Implemented PL/SQL & Application Layer](#implemented-plsql--application-layer)
8. [Innovation(Streamlit)](#phase-vii-live-security-monitoring-dashboard)
9. [Folder Structure](#folder-structure)
10. [Getting Started](#getting-started)
11. [Roadmap](#roadmap)

---

## Problem Statement

### Real-world scenario: Equity Bank Rwanda, 14–18 February 2026

Between **14 and 18 February 2026**, a criminal network is alleged to have breached the systems of **Equity Bank Rwanda** and drained roughly **Rwf 4.7–4.9 billion (≈ US$3.2–3.4 million)**, reportedly by exploiting the bank's mobile-money float system. Investigators arrested **35 suspects**, including **two IT employees in data-centre operations**, which points to insider involvement. The bank only publicly disclosed the suspicious activity on **15 March 2026**, about a month after the fraud window. It said most transactions were reversed within 24 hours and that no customer funds were lost.

### Why it matters for this project

The attack window began on **Saturday, 14 February**, outside normal working hours, and ran through the following days. Activity like this is exactly what a static, perimeter-based log collector tends to catch late:

- **After-hours access** by accounts that normally work office hours goes unnoticed until a person reviews the logs.
- **Insider credentials** look legitimate, so a single rule (e.g. "wrong password") never fires.
- **Detection latency** (here, weeks to public disclosure) lets funds move before the account is stopped.

> **Scenario note:** Public reports describe the insider involvement and the 14–18 February window. They do not publish the login-level details, so the after-hours logins in this project are a **simulated reconstruction** of the scenario using synthetic data, not real Equity Bank logs.

### The problem this project solves

Enterprises need identity-threat detection **inside the data layer**, where it can react immediately. This project builds an Oracle PL/SQL engine that ingests normalized authentication logs, **scores every login with a dynamic risk score** (after-hours time, failure bursts, location mismatch), **automatically quarantines** accounts that cross the critical threshold, and keeps immutable audit trails—paired with a live Streamlit security monitoring dashboard in **Phase VII**.

---

## Objectives

**Main objective:** Build an Oracle PL/SQL engine that ingests authentication logs, evaluates identity-risk rules, automatically quarantines compromised accounts, alerts security engineers, and surfaces live telemetry via an interactive security dashboard.

**Specific objectives**

1. Design a normalized (**3NF**) schema for departments, employees, authentication logs, security alerts, risk rules, quarantines, and incident audits with no redundancy.
2. Develop a modular PL/SQL package with a **dynamic risk-scoring engine** that detects **after-hours logins** (the Equity Bank Rwanda scenario), **brute-force attacks**, and **office-vs-country geolocation mismatches** in real time.
3. **Automatically quarantine** high-risk accounts and enforce DML guardrails through triggers, bind-variable search procedures, and **autonomous-transaction logging** (`PRAGMA AUTONOMOUS_TRANSACTION`) so evidence survives rollbacks.
4. Schedule a nightly job with `DBMS_SCHEDULER` to evaluate daily threat metrics, identify repeat-offender IP subnets, and publish security summaries.
5. Deliver **Phase VII** with a live `python-oracledb` + Streamlit monitoring dashboard (KPIs, daily login trends, country risk breakdown, rotating 3D orthographic traffic globe, CSV exports, and live PL/SQL security tests), complete documentation, and a 10-slide defense presentation.

---

## System Overview & 8-Stage Data Pipeline

![FRIDAY business process diagram](image/friday.png)

### 8-Stage End-to-End Data & Security Pipeline

```mermaid
flowchart LR
    S1["1. Ingestion: EMPLOYEES and AUTH_LOGS"]
    S2["2. Input Guardrails: prc_safe_employee_search"]
    S3["3. Trigger Enforcement: Phase VI DML Guardrails"]
    S4["4. Threat Scoring: pkg_friday_security"]
    S5["5. Audit Persistence: INCIDENT_AUDITS"]
    S6["6. Thin DB Connector: python-oracledb and .env"]
    S7["7. Live Visuals: Streamlit and 3D Globe"]
    S8["8. Reporting and Defense: CSV, README, Slides"]

    S1 --> S2 --> S3 --> S4 --> S5 --> S6 --> S7 --> S8
```

| Stage | Name | Component / Mechanism | Output / Deliverable |
|---|---|---|---|
| **1** | Raw Data Ingestion | `EMPLOYEES`, `AUTH_LOGS` (`LOGIN_TIMESTAMP`, `IP_ADDRESS`, `COUNTRY`, `SUCCESS_FLAG`) | Normalized authentication & identity records |
| **2** | Input Sanitization | `prc_safe_employee_search` with bind parameters | Safe parameterized queries immune to SQL injection (`' OR '1'='1`) |
| **3** | DML & Policy Triggers | Phase VI triggers (`trg_quarantine_account` & policy/schedule checks) | Blocked unauthorized writes & enforced operating rules |
| **4** | Threat Detection Engine | `pkg_friday_security.run_batch_threat_scan` & `calculate_risk_score` | Risk scores (0–100), failure counts & flagged users |
| **5** | Immutable Audit Trail | `INCIDENT_AUDITS` (`AUDIT_REVIEW_ID`, `EMPLOYEE_ID`, `REVIEWER_NOTES`, `REVIEWED_AT`) | Forensic audit records preserved across rollbacks |
| **6** | Application Connectivity | `innovation/app.py` via `python-oracledb` (Thin mode) + `python-dotenv` | Live session bound to `B_20252SEN241_ELOIS_FRIDAY_DB` as `ELOIS_ADMIN` |
| **7** | Real-Time Dashboard | Streamlit UI + Plotly charts + 3D orthographic globe (Kigali HQ arcs) | Interactive KPIs, daily success/failure chart, country bars & globe |
| **8** | Exports & Documentation | CSV downloads, `README.md`, 8-stage pipeline diagram & 10-slide deck | Final Phase VII defense package |

---

## Data Source

| Item | Details |
|---|---|
| **Dataset** | Cybersecurity SQL Lab – Authentication & Employee Dataset |
| **Link** | https://github.com/JQCVSC/Cybersecurity-SQL-Lab |
| **Contents** | Authentication attempt logs (`AUTH_LOGS`) and organizational employee records (`EMPLOYEES`) |
| **Licence** | MIT (open educational, academic, and development use) |
| **Personal data** | None – simulated usernames, synthetic device IDs, mock IP ranges |

---

## Innovation: Dynamic Risk-Scoring Engine + Automated Account Quarantine

Instead of fixed pass/fail rules, every login is evaluated by a **dynamic risk score (0–100)** that combines weighted signals read from the `Risk_Rules` table, so analysts can tune detection without changing code.

| Signal | Example from the Equity Bank scenario | Effect |
|---|---|---|
| **After-hours login** | Staff account active on Saturday 14 Feb, outside working hours | Adds `score_weight` for the rule |
| **Failure burst** | 3 or more failed logins within a 5-minute rolling window | Adds weight, scaled by failure count |
| **Geo/office mismatch** | Login from a country other than the employee's office | Adds weight |
| **Compounding** | Several signals in the same session | Scores add up (capped at 100), so a "normal-looking" insider login still escalates |

**Automated quarantine:** when the score reaches the **critical threshold**, the engine writes a `CRITICAL` alert. The trigger `trg_quarantine_account` then sets `Employees.account_status = 'LOCKED'` and records the case in `Quarantined_Accounts` / `INCIDENT_AUDITS`. Audit writes use `PRAGMA AUTONOMOUS_TRANSACTION` so forensic evidence survives rollbacks in the calling session.

**Supporting tools:** `DBMS_SCHEDULER` runs a nightly 23:59 summary of daily threat metrics and repeat-offender IP subnets.

---

## Database Design

### Core & Audit Tables

| # | Table | Key Columns |
|---|---|---|
| 1 | `DEPARTMENTS` | `DEPARTMENT_ID`, `DEPARTMENT_NAME`, `OFFICE_CODE`, `BUILDING_LOCATION` |
| 2 | `EMPLOYEES` | `EMPLOYEE_ID`, `USERNAME`, `DEVICE_ID`, `DEPARTMENT`, `OFFICE`, `ACCOUNT_STATUS`, `CREATED_AT` |
| 3 | `AUTH_LOGS` | `LOG_ID`, `EMPLOYEE_ID`, `LOGIN_TIMESTAMP`, `IP_ADDRESS`, `COUNTRY`, `SUCCESS_FLAG` |
| 4 | `INCIDENT_AUDITS` | `AUDIT_REVIEW_ID`, `EMPLOYEE_ID`, `REVIEWER_NOTES`, `REVIEWED_AT` |
| 5 | `SECURITY_ALERTS` | `ALERT_ID`, `EMPLOYEE_ID`, `LOG_ID`, `ALERT_TYPE`, `SEVERITY`, `DETECTED_AT`, `STATUS` |
| 6 | `RISK_RULES` | `RULE_ID`, `RULE_NAME`, `SCORE_WEIGHT`, `THRESHOLD_VALUE`, `IS_ACTIVE` |
| 7 | `QUARANTINED_ACCOUNTS` | `QUARANTINE_ID`, `EMPLOYEE_ID`, `REASON`, `LOCKED_AT`, `UNLOCKED_AT`, `UNLOCKED_BY` |

### Entity Relationships

```mermaid
erDiagram
    DEPARTMENTS ||--o{ EMPLOYEES : employs
    EMPLOYEES ||--o{ AUTH_LOGS : generates
    EMPLOYEES ||--o{ INCIDENT_AUDITS : reviewed_in
    EMPLOYEES ||--o{ SECURITY_ALERTS : triggers
    AUTH_LOGS ||--o{ SECURITY_ALERTS : "evidence for"
    EMPLOYEES ||--o{ QUARANTINED_ACCOUNTS : "subject of"
    RISK_RULES }o--o{ SECURITY_ALERTS : "defines"
```

---

## Implemented PL/SQL & Application Layer

| Component | Name | Purpose |
|---|---|---|
| **Package** | `pkg_friday_security` | Encapsulates threat scanning (`run_batch_threat_scan`), risk evaluation, and account quarantine logic. |
| **Safe Search Procedure** | `prc_safe_employee_search` | Executes parameterized employee lookups via bind variables and `SYS_REFCURSOR` to prevent SQL injection. |
| **Function** | `calculate_risk_score` | Computes composite threat scores (**0–100**) from failure bursts, after-hours activity, and geo/office mismatches. |
| **Triggers** | `trg_quarantine_account` & Phase VI guardrails | Automatically locks accounts on critical thresholds and blocks restricted/unauthorized DML operations. |
| **Scheduler job** | Nightly at **23:59** | Aggregates 24-hour threat stats, flags high-risk IP subnets, and archives resolved alerts. |
| **Phase VII Dashboard** | `innovation/app.py` | Streamlit + `python-oracledb` (Thin mode) + Plotly UI connected to `B_20252SEN241_ELOIS_FRIDAY_DB`. |

---

## Phase VII Live Security Monitoring Dashboard

The Phase VII web application (`innovation/app.py`) connects directly to `B_20252SEN241_ELOIS_FRIDAY_DB` under `ELOIS_ADMIN` using `python-oracledb` in **Thin mode** (no Oracle Instant Client required).

### Key Dashboard Capabilities
- **Sidebar Navigation & Filters:** Switch across **Dashboard**, **Failed logins**, **Anomalies**, **Employees**, and **Reports**; filter by **Date range**, **Department**, and **Failed-login threshold** slider; click **Run detection** to execute `pkg_friday_security.run_batch_threat_scan`.
- **KPI Summary Cards:** Displays **Total logins** (and unique employees), **Failed logins**, **Flagged users** (`>= threshold`), and **Unusual-country logins** outside expected East African countries (`Rwanda`, `Kenya`, `Uganda`, `Tanzania`).
- **Trends & Country Breakdown:** Interactive Plotly line chart comparing daily **Success** vs. **Failed** logins alongside horizontal country share bars (highlighting non-expected countries in red).
- **3D Rotating Global Traffic & Threat Globe:** Orthographic 3D globe (`build_traffic_globe`) plotting great-circle trajectories from origin countries into **Kigali HQ (`Rwanda`)**, color-coded by risk with **Spin** / **Pause** controls and mouse drag inspection.
- **Live Security Tests & Exports:** Test `prc_safe_employee_search` against SQLi payloads (`' OR '1'='1`), test Phase VI DML trigger enforcement, inspect `INCIDENT_AUDITS`, and export CSV reports.

### Phase VII Proof Screenshots (`innovation/screenshots/`)
- `innovation/screenshots/dashboard_overview.png` — Live KPIs, daily login chart, country breakdown, and 3D rotating traffic globe with `B_20252SEN241_ELOIS_FRIDAY_DB` / `ELOIS_ADMIN` sidebar footer.
- `innovation/screenshots/anomalies_security_tests.png` — Live execution of `prc_safe_employee_search`, trigger enforcement check, and `INCIDENT_AUDITS` table view.

---

## Folder Structure

```text
.
├── data/
│   └── sample_auth_logs.sql
├── docs/
│   ├── research/
│   │   └── log_management_standards.md
│   ├── proposal/
│   │   └── project_proposal.pdf
│   └── presentation/
│       └── slides.pdf
├── innovation/
│   ├── app.py
│   ├── requirements.txt
│   ├── README.md
│   ├── .env.example
│   └── screenshots/
├── sql/
│   ├── 01_schema_ddl.sql
│   ├── 02_seed_data.sql
│   ├── 03_security_package.sql
│   ├── 04_triggers_and_rules.sql
│   └── 05_scheduler_jobs.sql
└── README.md
```

---

## Getting Started

> Prerequisites: Oracle Database (XE 21c or later recommended) with PDB `B_20252SEN241_ELOIS_FRIDAY_DB`, VS Code SQL Developer Extension / SQL*Plus, and Python 3.10+.

### 1. Deploy Database Objects & Seed Data

```sql
-- Run in order from the sql/ folder inside B_20252SEN241_ELOIS_FRIDAY_DB (ELOIS_ADMIN)
@01_schema_ddl.sql
@02_seed_data.sql
@03_security_package.sql
@04_triggers_and_rules.sql
@05_scheduler_jobs.sql
```

### 2. Configure Environment & Launch Phase VII Dashboard

```bash
cd innovation
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Edit `.env` with your local `ELOIS_ADMIN` credentials (**never commit `.env` to Git**; keep `<your_password>` in `README.md` and `.env.example`):

```env
ORACLE_USER=ELOIS_ADMIN
ORACLE_PASSWORD=<your_password>
ORACLE_DSN=localhost:1521/b_20252sen241_elois_friday_db
```

Start the dashboard:

```bash
streamlit run app.py
```

---

## Roadmap

- [x] Project proposal and problem definition
- [x] Schema design and DDL (3NF)
- [x] Seed data from the Cybersecurity SQL Lab dataset
- [x] PL/SQL threat detection package (`pkg_friday_security`) & safe search (`prc_safe_employee_search`)
- [x] Quarantine & policy triggers (`trg_quarantine_account`, Phase VI guardrails) and audit trail (`INCIDENT_AUDITS`)
- [x] `DBMS_SCHEDULER` nightly job
- [x] Phase VII live Streamlit + `python-oracledb` monitoring dashboard with 3D rotating globe
- [x] 8-stage data pipeline architecture & 10-slide defense presentation
- [ ] Capture final live screenshots in `innovation/screenshots/` and run pre-push secret check

---

## License & Attribution

Source dataset © its authors, used under the MIT License. Project code and Phase VII deliverables developed for academic purposes in INSY 8311.
