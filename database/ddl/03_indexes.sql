-- ============================================================
-- Name       : <YOUR NAME>
-- Student ID : <YOUR STUDENT ID>
-- Group      : <A/B/C/D>
-- Project    : Cybersecurity SQL Lab - Automated Account Quarantine
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 03_indexes.sql
-- Purpose: Index every FK column + frequently searched columns.
--          PK/UQ indexes already exist (created by 02_constraints.sql).

DEFINE index_ts = YOUR_INDEX_TABLESPACE

-- FK index: employees.department_id (join employees -> departments, parent delete check)
CREATE INDEX idx_employees_department_id ON employees (department_id) TABLESPACE &index_ts;

-- COMPOSITE + FK index: employee_id leads, so it also covers the FK on auth_logs.employee_id.
-- Serves "failed logins per employee in a time window" (the >3 attempts rule).
CREATE INDEX idx_auth_logs_emp_success_time ON auth_logs (employee_id, success_flag, login_timestamp) TABLESPACE &index_ts;

-- FUNCTION-BASED: daily summaries group/filter on the date part only
CREATE INDEX idx_auth_logs_login_date ON auth_logs (TRUNC(login_timestamp)) TABLESPACE &index_ts;

-- FK indexes for the alert and quarantine tables (needed for fast CASCADE / SET NULL)
CREATE INDEX idx_security_alerts_employee_id      ON security_alerts (employee_id)      TABLESPACE &index_ts;
CREATE INDEX idx_security_alerts_log_id           ON security_alerts (log_id)           TABLESPACE &index_ts;
CREATE INDEX idx_quarantined_accounts_employee_id ON quarantined_accounts (employee_id) TABLESPACE &index_ts;

-- ------------------------------------------------------------
-- EXECUTION PLAN BEFORE / AFTER  (run AFTER the data is loaded)
-- Query: attempts from one source IP in a time window (brute-force hunting)
-- ------------------------------------------------------------
-- Pick a real IP from your data first:
--   SELECT ip_address, COUNT(*) FROM auth_logs GROUP BY ip_address ORDER BY 2 DESC FETCH FIRST 3 ROWS ONLY;
DEFINE test_ip = 10.0.0.5

-- BEFORE (idx_auth_logs_ip_time does not exist yet)
EXPLAIN PLAN SET STATEMENT_ID = 'before_idx' FOR
  SELECT COUNT(*) FROM auth_logs
  WHERE ip_address = '&test_ip' AND login_timestamp >= TIMESTAMP '2026-01-01 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before_idx', 'BASIC +COST'));

-- COMPOSITE index on source IP + time
CREATE INDEX idx_auth_logs_ip_time ON auth_logs (ip_address, login_timestamp) TABLESPACE &index_ts;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'AUTH_LOGS');

-- AFTER
EXPLAIN PLAN SET STATEMENT_ID = 'after_idx' FOR
  SELECT COUNT(*) FROM auth_logs
  WHERE ip_address = '&test_ip' AND login_timestamp >= TIMESTAMP '2026-01-01 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after_idx', 'BASIC +COST'));
-- Expected: TABLE ACCESS FULL (before) -> INDEX RANGE SCAN on idx_auth_logs_ip_time (after)
