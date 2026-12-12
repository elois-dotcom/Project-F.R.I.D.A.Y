# Phase V: Advanced PL/SQL Development & Security Automation

**Course:** INSY 8311 – Database Development with PL/SQL  
**Project:** Project F.R.I.D.A.Y. (Autonomous Threat & Insider Attack Detection Engine)  
**Name:** MUTABOBA Elois
**Group**: B
**ID**: 20252SEN241

---

## Part A: Design Answers

### 1. Business Problem & In-Database Logic Justification
* **Business Problem:** Project F.R.I.D.A.Y. protects enterprise banking infrastructure against two critical threat vectors: external high-velocity brute-force/credential-stuffing attacks and internal insider privilege abuse (unauthorized after-hours access or off-subnet logins).
* **Why In-Database Logic?**
  1. **Zero-Bypass Security:** Operating security triggers and procedures inside Oracle guarantees that no client application, web API, microservice, or ad-hoc SQL*Plus query can bypass authentication logging or account quarantines.
  2. **Performance & Latency:** In-database execution eliminates network round-trips during high-volume login processing. Evaluating failure windows and updating risk scores happens at memory speed directly on the data tables.
  3. **Atomic Enforcement:** Account locks (`account_status = 'LOCKED'`) and alert logging execute atomically inside the database engine using `PRAGMA AUTONOMOUS_TRANSACTION`, ensuring security logs persist even if an external transaction rolls back.

---

### 2. Data Type Adaptability (%TYPE & %ROWTYPE)
* **Strategy:** Every PL/SQL procedure, function, cursor, and variable explicitly inherits column data types using anchored declarations (`EMPLOYEES.username%TYPE`, `AUTH_LOGS%ROWTYPE`).
* **Future-Proofing:** If a column size or data type changes in the future (e.g., expanding `VARCHAR2(50)` to `VARCHAR2(100)` for corporate usernames, or changing `employee_id` from `NUMBER(10)` to `VARCHAR2(36)` UUID), the PL/SQL code automatically re-anchors during compilation without requiring manual code rewrites.

---

### 3. Avoiding Hard-Coded Values (Constants & Package Globals)
* **Strategy:** All business parameters, thresholds, and operational limits are defined as `CONSTANT` variables within the package specification or initialized from package variables.
* **Configurable Constants:**
  * `c_max_failed_attempts CONSTANT NUMBER := 3;` (Maximum failed logins before auto-lock)
  * `c_rolling_window_mins CONSTANT NUMBER := 5;` (Sliding time window in minutes)
  * `c_high_risk_threshold CONSTANT NUMBER := 75;` (Composite risk score threshold for alert escalation)
  * `c_night_start_hour CONSTANT NUMBER := 20;` & `c_night_end_hour CONSTANT NUMBER := 6;` (After-hours window)

---

### 4. Oracle Exception Handling & User-Friendly Errors
* **Strategy:** Every PL/SQL subprogram contains an explicit `EXCEPTION` block handling both Oracle predefined exceptions (`NO_DATA_FOUND`, `VALUE_ERROR`) and custom user-defined exceptions mapped to user-friendly messages via `RAISE_APPLICATION_ERROR`.
* **Error Mapping Table:**
  | Oracle Exception | Custom Error Code | User-Facing Message |
  | :--- | :--- | :--- |
  | `e_unknown_employee` | `ORA-20001` | "Authentication Failed: Specified username is not registered in the system." |
  | `e_account_locked` | `ORA-20002` | "Access Denied: Account is currently locked due to security quarantine." |
  | `e_invalid_ip_format` | `ORA-20003` | "System Error: Supplied IP address format is invalid IPv4." |
  | `OTHERS` | `ORA-20099` | "System Error: An unexpected security engine error occurred. Contact SOC." |

---

### 5. Transaction Control (COMMIT & ROLLBACK Guidelines)
* **Rule:** Core procedures and API subprograms **never** issue an unprompted `COMMIT` unless explicitly designed as an autonomous transaction daemon (`PRAGMA AUTONOMOUS_TRANSACTION`).
* **Justification:**
  * **Caller Control:** The calling application maintains transaction boundary control (e.g., committing an entire multi-step workflow).
  * **Autonomous Security Audits:** System security alerts (`SECURITY_ALERTS`) and account lockouts (`QUARANTINED_ACCOUNTS`) use `PRAGMA AUTONOMOUS_TRANSACTION` so that alert records are committed to disk immediately, regardless of whether the main login transaction succeeds or rolls back.

---

### 6. Window Functions & Business Intelligence
* **Analytics Queries (`plsql/analytics/08_window_function_threat_analysis.sql`):**
  1. `ROW_NUMBER() OVER (PARTITION BY department_id ORDER BY risk_score DESC)`: Ranks employees by threat risk score per department. *Decision:* Security leads inspect top-ranked users for potential insider threat investigations.
  2. `LAG(login_timestamp) OVER (PARTITION BY employee_id ORDER BY login_timestamp)`: Measures elapsed seconds between consecutive login attempts. *Decision:* Identifies automated botnet brute-force scripts operating under 2-second intervals.
  3. `SUM(CASE WHEN success_flag = 0 THEN 1 ELSE 0 END) OVER (PARTITION BY employee_id ORDER BY login_timestamp RANGE BETWEEN INTERVAL '5' MINUTE PRECEDING AND CURRENT ROW)`: Rolling 5-minute failure count. *Decision:* Triggers real-time account quarantines.

---

### 7. Compilation Verification Proof
* **Verification Query:**
  ```sql
  SELECT object_name, object_type, status 
  FROM user_objects 
  WHERE object_type IN ('PACKAGE', 'PACKAGE BODY', 'PROCEDURE', 'FUNCTION', 'TRIGGER')
  ORDER BY object_type, object_name;
  ```
* **Error Log Inspection:**
  ```sql
  SELECT * FROM user_errors WHERE name LIKE '%AUTH_SECURITY%' ORDER BY sequence;
  ```
  All compiled PL/SQL objects must return `STATUS = 'VALID'`.

---

### 8. Naming Conventions & Standard Enforcement
* **Standard Prefix Rules:**
  * Packages: `pkg_<name>` or `<name>_pkg` (e.g., `auth_security_pkg`)
  * Procedures: `p_<action>` (e.g., `p_log_authentication_event`)
  * Functions: `f_<purpose>` (e.g., `f_calculate_threat_risk_score`)
  * Parameters: `p_<name>` for `IN`, `p_out_<name>` for `OUT`, `p_io_<name>` for `IN OUT`
  * Local Variables: `v_<name>`
  * Constants: `c_<name>`
  * Cursors: `cur_<name>`
  * Exceptions: `e_<name>`
* **Why It Matters:** Consistent naming prevents variable shadowing, makes code reviews effortless, and clearly distinguishes PL/SQL variables from table column names in SQL statements.
