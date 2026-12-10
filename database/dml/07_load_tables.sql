-- ============================================================
-- Name       : MUTABOBA Elois
-- Student ID : 20252SEN241
-- Group      : B
-- Project    : friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 07_load_tables.sql
-- Purpose: Move cleaned staging data into the real tables, PARENTS FIRST.

-- 1. DEPARTMENTS (parent of employees)
INSERT INTO departments (department_name, office_code)
SELECT DISTINCT department, office FROM stg_employees_raw;

-- 2. EMPLOYEES (parent of logs, alerts, quarantine); account_status uses its DEFAULT
INSERT INTO employees (username, department_id, device_id)
SELECT s.username, d.department_id, s.device_id
FROM   stg_employees_raw s
JOIN   departments d ON d.department_name = s.department;

-- 3. AUTH_LOGS (child of employees): date + time merged into one TIMESTAMP,
--    success text converted to a number
INSERT INTO auth_logs (employee_id, login_timestamp, ip_address, country, success_flag)
SELECT e.employee_id,
       TO_TIMESTAMP(s.login_date || ' ' || s.login_time, 'YYYY-MM-DD HH24:MI:SS'),
       s.ip_address,
       s.country,
       TO_NUMBER(s.success_status)
FROM   stg_auth_logs_raw s
JOIN   employees e ON e.username = s.username;

-- 4. SECURITY_ALERTS (child of employees and logs): one CRITICAL alert for every
--    employee with more than 3 failed logins, pointing at their latest failed attempt
INSERT INTO security_alerts (employee_id, log_id, alert_type, severity)
SELECT f.employee_id, f.last_failed_log, 'REPEATED_FAILED_LOGINS', 'CRITICAL'
FROM  (SELECT employee_id,
              COUNT(*) AS fails,
              MAX(log_id) KEEP (DENSE_RANK LAST ORDER BY login_timestamp) AS last_failed_log
       FROM   auth_logs
       WHERE  success_flag = 0
       GROUP  BY employee_id
       HAVING COUNT(*) > 3) f;

-- QUARANTINED_ACCOUNTS is filled by the PL/SQL trigger (Phase VI), not by this load.
COMMIT;

-- Quick look
SELECT 'departments' AS tbl, COUNT(*) AS row_count FROM departments
UNION ALL SELECT 'employees',       COUNT(*) FROM employees
UNION ALL SELECT 'auth_logs',       COUNT(*) FROM auth_logs
UNION ALL SELECT 'security_alerts', COUNT(*) FROM security_alerts;
