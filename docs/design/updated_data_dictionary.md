# Data Dictionary: Cybersecurity SQL Lab (Phase IV)

**Name:** <YOUR NAME> | **Student ID:** <YOUR STUDENT ID> | **Group:** <A/B/C/D>
**Project:** Automated account quarantine for suspicious logins | **ERD:** `erd.png`

## 0. Changes since Phase II

| Change | Reason |
| :--- | :--- |
| `SECURITY_ALERTS.log_id` is now **nullable** | Needed for `ON DELETE SET NULL`: an alert must survive if its log row is purged. |
| New column `SECURITY_ALERTS.alert_status` (`OPEN`, `FALSE_POSITIVE`, `CONFIRMED`) | Records the SOC analyst's review result from the process flow. |
| New column `QUARANTINED_ACCOUNTS.released_at` | A lock needs an end date so unlocking after a false positive is recorded. |
| `EMPLOYEES.device_id` format check, `AUTH_LOGS` composite unique key | Project-specific data protection (see Section 2). |

---

## 1. Table justification

### 1.1 DEPARTMENTS
* **Purpose:** one row per organisational department and its office location.
* **Normalisation:** created for 3NF. In `EMPLOYEES`, `office` depends on `department`, not on the employee (`employee_id → department → office`). That is a transitive dependency, so department and office moved here.
* **Keys:** surrogate PK `department_id` (identity) because names and office codes can be renamed. `department_name` is UNIQUE because the business treats it as the natural identifier.

### 1.2 EMPLOYEES
* **Purpose:** one row per corporate user account: who they are, their department, their registered device, and whether the account is usable.
* **Normalisation:** in 3NF. Every non-key column describes the employee only. Department details live in `DEPARTMENTS`. Login events are not stored here. They moved to `AUTH_LOGS` (partial dependency on `username`).
* **Keys:** surrogate PK `employee_id`. `username` is UNIQUE because it is how users log in and how the raw files are matched.

### 1.3 AUTH_LOGS
* **Purpose:** one row per authentication attempt (event table).
* **Normalisation:** in 3NF. Each column describes the single event. Date and time were merged into one atomic `login_timestamp` (1NF).
* **Keys:** surrogate PK `log_id` because an event has no natural single-column key. UNIQUE on (`login_timestamp`, `employee_id`, `ip_address`) stops the same event being stored twice.

### 1.4 SECURITY_ALERTS
* **Purpose:** one row per threat detected by the risk rules, with the analyst's review result.
* **Normalisation:** in 3NF. Alert facts depend only on `alert_id`. A separate table is needed because an employee can raise many alerts (repeating group).
* **Keys:** surrogate PK `alert_id`. No UNIQUE column: the same employee can legitimately raise the same alert type more than once.

### 1.5 QUARANTINED_ACCOUNTS
* **Purpose:** audit history of automated account locks done by the PL/SQL trigger.
* **Normalisation:** in 3NF. An employee can be locked many times, so lock history cannot sit in `EMPLOYEES` without a repeating group.
* **Keys:** surrogate PK `quarantine_id`. Surrogate because one employee can have many lock records, so no natural key exists.

> No many-to-many relationship exists in this design, so no junction table is needed.

---

## 2. Data dictionary (columns)

### DEPARTMENTS
| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `department_id` | NUMBER(10) | No | PK (identity) `pk_departments` | Stable key that never changes even if the department is renamed. |
| `department_name` | VARCHAR2(60) | No | NOT NULL, UNIQUE `uq_departments_department_name` | Business name; must be unique so employees map to exactly one department. |
| `office_code` | VARCHAR2(20) | No | NOT NULL | Office building and room (e.g. `East-170`). Several departments may share an office, so not unique. |

### EMPLOYEES
| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `employee_id` | NUMBER(10) | No | PK (identity) `pk_employees` | Surrogate key used by every child table. |
| `username` | VARCHAR2(50) | No | NOT NULL, UNIQUE `uq_employees_username`, CHECK `ck_employees_username` (length ≥ 3) | Login identity; unique so logs match one person; the check blocks empty or one-letter names. |
| `department_id` | NUMBER(10) | No | NOT NULL, FK → DEPARTMENTS `fk_employees_departments` | Every employee belongs to a department. |
| `device_id` | VARCHAR2(10) | No | NOT NULL, CHECK `ck_employees_device_id` (`D` + 3 digits) | Registered computer (`D001` to `D020`); the format check rejects mistyped IDs. |
| `account_status` | VARCHAR2(10) | No | NOT NULL, DEFAULT `'ACTIVE'`, CHECK `ck_employees_account_status` | Account state used by the quarantine trigger; the check allows only `ACTIVE`, `LOCKED`, `SUSPENDED`. The default means new accounts start usable. |

### AUTH_LOGS
| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `log_id` | NUMBER(10) | No | PK (identity) `pk_auth_logs` | Unique event number. |
| `employee_id` | NUMBER(10) | No | NOT NULL, FK → EMPLOYEES `fk_auth_logs_employees` | Who tried to log in; a log without a person is meaningless. |
| `login_timestamp` | TIMESTAMP | No | NOT NULL, part of UNIQUE `uq_auth_logs_event` | Exact moment of the attempt (date and time merged from two raw columns). |
| `ip_address` | VARCHAR2(45) | No | NOT NULL, part of UNIQUE `uq_auth_logs_event` | Source address; 45 characters also fits IPv6. |
| `country` | VARCHAR2(60) | No | NOT NULL | Origin country, used to spot logins from unusual places. |
| `success_flag` | NUMBER(1) | No | NOT NULL, CHECK `ck_auth_logs_success_flag` (0 or 1) | Result of the attempt; one standard numeric flag replaces the mixed `TRUE/FALSE/1/0` text. |

### SECURITY_ALERTS
| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `alert_id` | NUMBER(10) | No | PK (identity) `pk_security_alerts` | Unique alert number. |
| `employee_id` | NUMBER(10) | No | NOT NULL, FK → EMPLOYEES `fk_security_alerts_employees` (CASCADE) | The account the alert is about; kept for fast per-employee queries (see design note in `normalization.md`). |
| `log_id` | NUMBER(10) | **Yes** | FK → AUTH_LOGS `fk_security_alerts_auth_logs` (SET NULL) | The event that triggered the alert; optional so the alert survives if old logs are purged. |
| `alert_type` | VARCHAR2(30) | No | NOT NULL, CHECK `ck_security_alerts_alert_type` | Threat class (`REPEATED_FAILED_LOGINS`, `AFTER_HOURS`); the check keeps categories consistent for reports. |
| `severity` | VARCHAR2(10) | No | NOT NULL, CHECK `ck_security_alerts_severity` | `LOW`, `MEDIUM`, `HIGH`, `CRITICAL`; only `CRITICAL` triggers a lock. |
| `alert_status` | VARCHAR2(15) | No | NOT NULL, DEFAULT `'OPEN'`, CHECK `ck_security_alerts_status` | Analyst review result: `OPEN`, `FALSE_POSITIVE`, `CONFIRMED`. Every alert starts open. |
| `detected_at` | TIMESTAMP | No | NOT NULL, DEFAULT `SYSTIMESTAMP` | When the engine raised the alert; the default stamps it automatically. |

### QUARANTINED_ACCOUNTS
| Column | Data type | Null? | Constraint | Why / description |
| :--- | :--- | :---: | :--- | :--- |
| `quarantine_id` | NUMBER(10) | No | PK (identity) `pk_quarantined_accounts` | Unique lock record. |
| `employee_id` | NUMBER(10) | No | NOT NULL, FK → EMPLOYEES `fk_quarantined_employees` (NO ACTION) | The locked account; history must stay tied to a real employee. |
| `reason` | VARCHAR2(200) | No | NOT NULL | Why the trigger locked the account, needed for the audit trail. |
| `locked_at` | TIMESTAMP | No | NOT NULL, DEFAULT `SYSTIMESTAMP` | Time of the lock, filled automatically. |
| `released_at` | TIMESTAMP | **Yes** | CHECK `ck_quarantined_released_at` (NULL or ≥ `locked_at`) | Empty while the account is locked; the check stops a release date before the lock date. |

---

## 3. Referential actions (Task 4)

### 3.1 Rules supported by Oracle

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
| :--- | :--- | :--- | :--- |
| `ON DELETE CASCADE` | Supported | Deleting the parent row automatically deletes all its child rows. | Use when the child has no meaning without the parent (e.g. alerts of a removed test account). Avoid for audit or financial history. |
| `ON DELETE SET NULL` | Supported (FK column must be nullable) | The parent is deleted and the child's FK column becomes NULL; the child row stays. | Use when the child is still valuable on its own, such as an alert whose old log row was purged. |
| `NO ACTION` / `RESTRICT` | `NO ACTION` is Oracle's default (no clause written). `RESTRICT` is not supported in Oracle. | The delete is rejected with ORA-02292 if any child row exists. | Use for history that must never be lost (login logs, lock audit) and for reference data in use (departments). |
| `ON UPDATE CASCADE` | Not supported in Oracle | Not available; changing a parent key that has children fails. | See Section 3.3 for how key updates are handled instead. |

### 3.2 Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
| :--- | :--- | :--- | :--- | :--- |
| `fk_employees_departments` | EMPLOYEES | DEPARTMENTS | NO ACTION | A department that still has staff must not be deleted. |
| `fk_auth_logs_employees` | AUTH_LOGS | EMPLOYEES | NO ACTION | Login history is security evidence and must never vanish. Accounts are deactivated, not deleted. |
| `fk_security_alerts_employees` | SECURITY_ALERTS | EMPLOYEES | ON DELETE CASCADE | An alert about a person who no longer exists has no use. |
| `fk_security_alerts_auth_logs` | SECURITY_ALERTS | AUTH_LOGS | ON DELETE SET NULL | The alert stays on record even if the old log row is archived or purged. |
| `fk_quarantined_employees` | QUARANTINED_ACCOUNTS | EMPLOYEES | NO ACTION | The lock history is an audit trail and cannot disappear silently. |

### 3.3 Handling key updates without `ON UPDATE CASCADE`
Oracle cannot cascade a changed primary key to child rows. This design avoids the problem because every table uses a **surrogate identity key** that never changes; business values such as `username` or `office_code` live in ordinary columns and can be edited in one row without touching any foreign key. If a key really must change, the safe route is: insert a new parent row, `UPDATE` the child rows to the new key, then delete the old parent. Alternatives are deferrable constraints or a trigger that updates the children.

---

## 4. Indexes (Task 5)

| Index | Table (columns) | Type | Justification |
| :--- | :--- | :--- | :--- |
| `idx_employees_department_id` | EMPLOYEES (`department_id`) | FK | Speeds the employees-to-departments join and the NO ACTION parent check. |
| `idx_auth_logs_emp_success_time` | AUTH_LOGS (`employee_id`, `success_flag`, `login_timestamp`) | Composite + FK | `employee_id` leads, so it covers the FK; also serves "failed logins per employee in a time window" (the 3-attempt rule). |
| `idx_auth_logs_login_date` | AUTH_LOGS (`TRUNC(login_timestamp)`) | Function-based | Daily summary views group and filter by date only. |
| `idx_auth_logs_ip_time` | AUTH_LOGS (`ip_address`, `login_timestamp`) | Composite | Hunting repeated attempts from one source IP; used for the before/after execution plan. |
| `idx_security_alerts_employee_id` | SECURITY_ALERTS (`employee_id`) | FK | Prevents a full scan when deleting an employee (CASCADE). |
| `idx_security_alerts_log_id` | SECURITY_ALERTS (`log_id`) | FK | Prevents a full scan when deleting a log (SET NULL). |
| `idx_quarantined_accounts_employee_id` | QUARANTINED_ACCOUNTS (`employee_id`) | FK | Fast lock-history lookup and parent-delete check. |

Primary key and unique constraints create their own unique indexes automatically (stored in the index tablespace). All indexes are in the Phase III index tablespace.

---

## 5. Views (Task 6)

| View | Purpose | Protection |
| :--- | :--- | :--- |
| `vw_auth_report` | Reporting view joining `AUTH_LOGS`, `EMPLOYEES` and `DEPARTMENTS` into one readable login report. | `WITH READ ONLY`: logs are evidence and must not be edited through a report. |
| `vw_daily_login_summary` | Summary view (`GROUP BY` day): attempts, successes, failures, failure %. | `WITH READ ONLY` |
| `vw_employee_risk_summary` | Summary view (`GROUP BY` employee): failed logins and alerts raised. | `WITH READ ONLY` |
| `vw_active_employees` | Lists only `ACTIVE` accounts. | `WITH CHECK OPTION`: updates through the view cannot move a row out of it, so an account cannot be locked outside the quarantine process. |
