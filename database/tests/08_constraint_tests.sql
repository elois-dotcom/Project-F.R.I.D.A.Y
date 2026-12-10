-- ============================================================
-- Name       :     MUTABOBA Elois
-- Student ID : 20252sen241
-- Group      : B
-- Project    : friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 08_constraint_tests.sql
-- Purpose: Prove every constraint type rejects bad data.
-- Each statement marked [FAILS] must
-- raise the Oracle error shown. Screenshot the output, including your PDB name:
SHOW CON_NAME
SET SERVEROUTPUT ON

-- 1. PRIMARY KEY  [FAILS]  expected: ORA-00001 unique constraint (PK_DEPARTMENTS) violated
INSERT INTO departments (department_id, department_name, office_code)
SELECT department_id, 'Duplicate Key Dept', 'X-999' FROM departments WHERE ROWNUM = 1;

-- 2. NOT NULL  [FAILS]  expected: ORA-01400 cannot insert NULL into ("EMPLOYEES"."USERNAME")
INSERT INTO employees (username, department_id, device_id)
VALUES (NULL, (SELECT MIN(department_id) FROM departments), 'D950');

-- 3. UNIQUE  [FAILS]  expected: ORA-00001 unique constraint (UQ_EMPLOYEES_USERNAME) violated
INSERT INTO employees (username, department_id, device_id)
SELECT username, department_id, 'D951' FROM employees WHERE ROWNUM = 1;

-- 3b. UNIQUE (composite)  [FAILS]  expected: ORA-00001 ... (UQ_AUTH_LOGS_EVENT) violated
INSERT INTO auth_logs (employee_id, login_timestamp, ip_address, country, success_flag)
SELECT employee_id, login_timestamp, ip_address, country, success_flag FROM auth_logs WHERE ROWNUM = 1;

-- 4. FOREIGN KEY  [FAILS]  expected: ORA-02291 integrity constraint (FK_AUTH_LOGS_EMPLOYEES) violated - parent key not found
INSERT INTO auth_logs (employee_id, login_timestamp, ip_address, country, success_flag)
VALUES (999999, SYSTIMESTAMP, '10.0.0.99', 'RW', 0);

-- 5. CHECK  [FAILS]  expected: ORA-02290 check constraint (CK_EMPLOYEES_ACCOUNT_STATUS) violated
UPDATE employees SET account_status = 'DELETED' WHERE ROWNUM = 1;

-- 5b. CHECK  [FAILS]  expected: ORA-02290 check constraint (CK_AUTH_LOGS_SUCCESS_FLAG) violated
UPDATE auth_logs SET success_flag = 2 WHERE ROWNUM = 1;

-- 5c. CHECK on dates  [FAILS]  expected: ORA-02290 check constraint (CK_QUARANTINED_RELEASED_AT) violated
INSERT INTO quarantined_accounts (employee_id, reason, locked_at, released_at)
VALUES ((SELECT MIN(employee_id) FROM employees), 'test', SYSTIMESTAMP, SYSTIMESTAMP - INTERVAL '1' DAY);

-- 6. DEFAULT  [WORKS]  account_status is not supplied and becomes 'ACTIVE'
INSERT INTO employees (username, department_id, device_id)
VALUES ('tmp_default_test', (SELECT MIN(department_id) FROM departments), 'D952');
SELECT username, account_status FROM employees WHERE username = 'tmp_default_test';

-- 7. WITH CHECK OPTION view  [FAILS]  expected: ORA-01402 view WITH CHECK OPTION where-clause violation
UPDATE vw_active_employees SET account_status = 'LOCKED' WHERE ROWNUM = 1;

ROLLBACK;   -- undo the DEFAULT test row

-- 8. CONSTRAINT STATUS (all must be ENABLED and VALIDATED)
SELECT constraint_name, constraint_type, table_name, status, validated
FROM   user_constraints
WHERE  table_name IN ('DEPARTMENTS','EMPLOYEES','AUTH_LOGS','SECURITY_ALERTS','QUARANTINED_ACCOUNTS')
ORDER  BY table_name, constraint_type, constraint_name;
-- constraint_type: P = primary key, U = unique, R = foreign key, C = check / not null
