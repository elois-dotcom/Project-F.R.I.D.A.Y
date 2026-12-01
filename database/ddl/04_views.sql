-- ============================================================
-- Name       : <YOUR NAME>
-- Student ID : <YOUR STUDENT ID>
-- Group      : <A/B/C/D>
-- Project    : Cybersecurity SQL Lab - Automated Account Quarantine
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 04_views.sql
-- Purpose: Reporting view, summary view, protected views.

-- 1. REPORTING view: joins 3 tables into one readable login report
CREATE OR REPLACE VIEW vw_auth_report AS
SELECT l.log_id,
       e.username,
       d.department_name,
       d.office_code,
       l.login_timestamp,
       l.ip_address,
       l.country,
       CASE l.success_flag WHEN 1 THEN 'SUCCESS' ELSE 'FAILED' END AS login_result
FROM   auth_logs l
JOIN   employees e   ON e.employee_id = l.employee_id
JOIN   departments d ON d.department_id = e.department_id
WITH READ ONLY;
-- WITH READ ONLY: it is a report, nobody should edit logs through it (logs are audit evidence).

-- 2. SUMMARY view: GROUP BY - logins per day
CREATE OR REPLACE VIEW vw_daily_login_summary AS
SELECT TRUNC(login_timestamp)                           AS login_day,
       COUNT(*)                                         AS total_attempts,
       SUM(CASE WHEN success_flag = 1 THEN 1 ELSE 0 END) AS successful,
       SUM(CASE WHEN success_flag = 0 THEN 1 ELSE 0 END) AS failed,
       ROUND(100 * SUM(CASE WHEN success_flag = 0 THEN 1 ELSE 0 END) / COUNT(*), 1) AS failure_pct
FROM   auth_logs
GROUP  BY TRUNC(login_timestamp)
WITH READ ONLY;

-- 3. SUMMARY view: GROUP BY - failed attempts and alerts per employee
CREATE OR REPLACE VIEW vw_employee_risk_summary AS
SELECT e.employee_id,
       e.username,
       e.account_status,
       COUNT(DISTINCT CASE WHEN l.success_flag = 0 THEN l.log_id END) AS failed_logins,
       COUNT(DISTINCT a.alert_id)                                      AS alerts_raised
FROM   employees e
LEFT JOIN auth_logs l       ON l.employee_id = e.employee_id
LEFT JOIN security_alerts a ON a.employee_id = e.employee_id
GROUP  BY e.employee_id, e.username, e.account_status
WITH READ ONLY;

-- 4. PROTECTED view: WITH CHECK OPTION
-- Used here (not READ ONLY) because the SOC may update ACTIVE accounts through it,
-- but WITH CHECK OPTION stops any update that would push a row out of the view,
-- e.g. setting an ACTIVE account to LOCKED outside the quarantine process.
CREATE OR REPLACE VIEW vw_active_employees AS
SELECT employee_id, username, department_id, device_id, account_status
FROM   employees
WHERE  account_status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT vw_active_employees_ck;
