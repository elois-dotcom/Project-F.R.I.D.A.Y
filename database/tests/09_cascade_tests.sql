-- ============================================================
-- Name       : mutaboba elois
-- Student ID : 20252sen241
-- Group      : B
-- Project    : friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 09_cascade_tests.sql
-- Purpose: Demonstrate ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION.
-- All test rows are temporary and removed by the final ROLLBACK.
alter session set container= b_2025sen241_elois_friday;
SHOW CON_NAME
SET SERVEROUTPUT ON

-- ---------- TEST DATA ----------
INSERT INTO employees (username, department_id, device_id)
VALUES ('tmp_cascade', (SELECT MIN(department_id) FROM departments), 'D901');
INSERT INTO employees (username, department_id, device_id)
VALUES ('tmp_setnull', (SELECT MIN(department_id) FROM departments), 'D902');

INSERT INTO auth_logs (employee_id, login_timestamp, ip_address, country, success_flag)
VALUES ((SELECT employee_id FROM employees WHERE username='tmp_setnull'), SYSTIMESTAMP, '10.9.9.9', 'RW', 0);

INSERT INTO security_alerts (employee_id, log_id, alert_type, severity)
VALUES ((SELECT employee_id FROM employees WHERE username='tmp_cascade'), NULL, 'AFTER_HOURS', 'LOW');
INSERT INTO security_alerts (employee_id, log_id, alert_type, severity)
VALUES ((SELECT employee_id FROM employees WHERE username='tmp_setnull'),
        (SELECT log_id FROM auth_logs WHERE ip_address='10.9.9.9'), 'REPEATED_FAILED_LOGINS', 'HIGH');

-- ---------- 1. ON DELETE CASCADE  (fk_security_alerts_employees) ----------
PROMPT === CASCADE: alerts of tmp_cascade BEFORE deleting the employee
SELECT COUNT(*) AS alerts_before FROM security_alerts
WHERE  employee_id = (SELECT employee_id FROM employees WHERE username='tmp_cascade');

DELETE FROM employees WHERE username = 'tmp_cascade';

PROMPT === CASCADE: alerts AFTER (expected 0 - child rows deleted with the parent)
SELECT COUNT(*) AS alerts_after FROM security_alerts a
WHERE  NOT EXISTS (SELECT 1 FROM employees e WHERE e.employee_id = a.employee_id);

-- ---------- 2. ON DELETE SET NULL  (fk_security_alerts_auth_logs) ----------
PROMPT === SET NULL: alert BEFORE deleting its log row
SELECT alert_id, log_id FROM security_alerts
WHERE  employee_id = (SELECT employee_id FROM employees WHERE username='tmp_setnull');

DELETE FROM auth_logs WHERE ip_address = '10.9.9.9';

PROMPT === SET NULL: alert AFTER (expected: row still exists, log_id is NULL)
SELECT alert_id, log_id FROM security_alerts
WHERE  employee_id = (SELECT employee_id FROM employees WHERE username='tmp_setnull');

-- ---------- 3. NO ACTION (delete is rejected) ----------
-- 3a [FAILS] expected: ORA-02292 integrity constraint (FK_EMPLOYEES_DEPARTMENTS) violated - child record found
DELETE FROM departments WHERE department_id = (SELECT MIN(department_id) FROM departments);

-- 3b [FAILS] expected: ORA-02292 ... (FK_AUTH_LOGS_EMPLOYEES) violated - child record found
DELETE FROM employees WHERE employee_id = (SELECT employee_id FROM auth_logs WHERE ROWNUM = 1);

-- 3c [FAILS] expected: ORA-02292 ... (FK_QUARANTINED_EMPLOYEES) violated - child record found
INSERT INTO quarantined_accounts (employee_id, reason)
VALUES ((SELECT employee_id FROM employees WHERE username='tmp_setnull'), 'test lock');
DELETE FROM employees WHERE username = 'tmp_setnull';

ROLLBACK;   -- remove every temporary row
