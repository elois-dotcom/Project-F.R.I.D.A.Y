-- ============================================================
-- Name       : <YOUR NAME>
-- Student ID : <YOUR STUDENT ID>
-- Group      : <A/B/C/D>
-- Project    : Cybersecurity SQL Lab - Automated Account Quarantine
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 02_constraints.sql
-- Purpose: Add named PK, UNIQUE, CHECK and FOREIGN KEY constraints.
--          Everything is created ENABLED VALIDATE (tables are still empty).

DEFINE index_ts = YOUR_INDEX_TABLESPACE

-- Primary keys (surrogate identity keys; backing index in the index tablespace)
ALTER TABLE departments          ADD CONSTRAINT pk_departments          PRIMARY KEY (department_id) USING INDEX TABLESPACE &index_ts;
ALTER TABLE employees            ADD CONSTRAINT pk_employees            PRIMARY KEY (employee_id)   USING INDEX TABLESPACE &index_ts;
ALTER TABLE auth_logs            ADD CONSTRAINT pk_auth_logs            PRIMARY KEY (log_id)        USING INDEX TABLESPACE &index_ts;
ALTER TABLE security_alerts      ADD CONSTRAINT pk_security_alerts      PRIMARY KEY (alert_id)      USING INDEX TABLESPACE &index_ts;
ALTER TABLE quarantined_accounts ADD CONSTRAINT pk_quarantined_accounts PRIMARY KEY (quarantine_id) USING INDEX TABLESPACE &index_ts;

-- Unique constraints
ALTER TABLE departments ADD CONSTRAINT uq_departments_department_name UNIQUE (department_name) USING INDEX TABLESPACE &index_ts;
ALTER TABLE employees   ADD CONSTRAINT uq_employees_username          UNIQUE (username)        USING INDEX TABLESPACE &index_ts;
-- Same person, same moment, same IP = the same event (blocks duplicate log rows)
ALTER TABLE auth_logs   ADD CONSTRAINT uq_auth_logs_event UNIQUE (login_timestamp, employee_id, ip_address) USING INDEX TABLESPACE &index_ts;

-- Check constraints
ALTER TABLE employees ADD CONSTRAINT ck_employees_account_status CHECK (account_status IN ('ACTIVE','LOCKED','SUSPENDED'));
ALTER TABLE employees ADD CONSTRAINT ck_employees_device_id      CHECK (REGEXP_LIKE(device_id, '^D[0-9]{3}$'));
ALTER TABLE employees ADD CONSTRAINT ck_employees_username       CHECK (LENGTH(username) >= 3);
ALTER TABLE auth_logs ADD CONSTRAINT ck_auth_logs_success_flag   CHECK (success_flag IN (0,1));
ALTER TABLE security_alerts ADD CONSTRAINT ck_security_alerts_alert_type CHECK (alert_type IN ('REPEATED_FAILED_LOGINS','AFTER_HOURS'));
ALTER TABLE security_alerts ADD CONSTRAINT ck_security_alerts_severity   CHECK (severity IN ('LOW','MEDIUM','HIGH','CRITICAL'));
ALTER TABLE security_alerts ADD CONSTRAINT ck_security_alerts_status     CHECK (alert_status IN ('OPEN','FALSE_POSITIVE','CONFIRMED'));
ALTER TABLE quarantined_accounts ADD CONSTRAINT ck_quarantined_released_at CHECK (released_at IS NULL OR released_at >= locked_at);

-- Foreign keys with the referential action chosen in Task 4
ALTER TABLE employees ADD CONSTRAINT fk_employees_departments
  FOREIGN KEY (department_id) REFERENCES departments (department_id);                         -- NO ACTION
ALTER TABLE auth_logs ADD CONSTRAINT fk_auth_logs_employees
  FOREIGN KEY (employee_id) REFERENCES employees (employee_id);                               -- NO ACTION
ALTER TABLE security_alerts ADD CONSTRAINT fk_security_alerts_employees
  FOREIGN KEY (employee_id) REFERENCES employees (employee_id) ON DELETE CASCADE;             -- CASCADE
ALTER TABLE security_alerts ADD CONSTRAINT fk_security_alerts_auth_logs
  FOREIGN KEY (log_id) REFERENCES auth_logs (log_id) ON DELETE SET NULL;                      -- SET NULL
ALTER TABLE quarantined_accounts ADD CONSTRAINT fk_quarantined_employees
  FOREIGN KEY (employee_id) REFERENCES employees (employee_id);                               -- NO ACTION
