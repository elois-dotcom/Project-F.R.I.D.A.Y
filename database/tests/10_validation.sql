-- ============================================================
-- Name       : MUTABOBA Elois
-- Student ID : 20252sen241
-- Group      : B
-- Project    : Friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 10_validation.sql
-- Purpose: Row counts, orphan checks, constraint status and test queries.
SHOW CON_NAME

-- 1. Row counts: staging vs real tables
SELECT 'employees: staging -> table' AS check_name,
       (SELECT COUNT(*) FROM stg_employees_raw) AS staging_rows,
       (SELECT COUNT(*) FROM employees)         AS table_rows FROM dual
UNION ALL
SELECT 'auth_logs: staging -> table',
       (SELECT COUNT(*) FROM stg_auth_logs_raw),
       (SELECT COUNT(*) FROM auth_logs) FROM dual;
-- Raw file had 527 log rows; 12 exact duplicates were removed in 06_clean.sql,
-- so 515 is expected. Any further gap = usernames in the log file that do not
-- exist in employees (rows with no parent are not loaded). Find them with:
SELECT s.username, COUNT(*) AS skipped_rows
FROM   stg_auth_logs_raw s
WHERE  NOT EXISTS (SELECT 1 FROM employees e WHERE e.username = s.username)
GROUP  BY s.username;

-- 2. Orphan checks: every query must return 0
SELECT COUNT(*) AS employees_without_department FROM employees e
WHERE  NOT EXISTS (SELECT 1 FROM departments d WHERE d.department_id = e.department_id);
SELECT COUNT(*) AS logs_without_employee FROM auth_logs l
WHERE  NOT EXISTS (SELECT 1 FROM employees e WHERE e.employee_id = l.employee_id);
SELECT COUNT(*) AS alerts_without_employee FROM security_alerts a
WHERE  NOT EXISTS (SELECT 1 FROM employees e WHERE e.employee_id = a.employee_id);
SELECT COUNT(*) AS alerts_with_missing_log FROM security_alerts a
WHERE  a.log_id IS NOT NULL
AND    NOT EXISTS (SELECT 1 FROM auth_logs l WHERE l.log_id = a.log_id);

-- 3. Constraints still enabled and validated: must return NO ROWS
SELECT constraint_name, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('DEPARTMENTS','EMPLOYEES','AUTH_LOGS','SECURITY_ALERTS','QUARANTINED_ACCOUNTS')
AND   (status <> 'ENABLED' OR validated <> 'VALIDATED');

-- 4. JOIN: logins with employee and department
SELECT d.department_name, e.username, l.login_timestamp, l.ip_address, l.success_flag
FROM   auth_logs l
JOIN   employees e   ON e.employee_id = l.employee_id
JOIN   departments d ON d.department_id = e.department_id
ORDER  BY l.login_timestamp
FETCH FIRST 10 ROWS ONLY;

-- 5. GROUP BY: failed logins per department
SELECT d.department_name, COUNT(*) AS failed_logins
FROM   auth_logs l
JOIN   employees e   ON e.employee_id = l.employee_id
JOIN   departments d ON d.department_id = e.department_id
WHERE  l.success_flag = 0
GROUP  BY d.department_name
ORDER  BY failed_logins DESC;

-- 6. SUBQUERY: employees with more failed logins than the average employee
SELECT e.username, COUNT(*) AS failed_logins
FROM   auth_logs l
JOIN   employees e ON e.employee_id = l.employee_id
WHERE  l.success_flag = 0
GROUP  BY e.username
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM auth_logs
                                         WHERE success_flag = 0 GROUP BY employee_id));

-- 7. SUBQUERY: employees who have an alert but are not yet quarantined
SELECT username FROM employees
WHERE  employee_id IN (SELECT employee_id FROM security_alerts)
AND    employee_id NOT IN (SELECT employee_id FROM quarantined_accounts);
