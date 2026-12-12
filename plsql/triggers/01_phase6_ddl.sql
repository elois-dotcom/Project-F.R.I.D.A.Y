/*
==============================================================================
NAME: MUTABOBA Elois 
ID:20252SEN241
GROUP: B
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 01_phase6_ddl.sql
  Description: Creates HOLIDAYS table, AUDIT_LOGS table, and supporting sequences
==============================================================================
*/

-- 1. Create Sequences
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_holidays';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_holidays START WITH 1 INCREMENT BY 1 NOCACHE;

BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE seq_audit_log';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE seq_audit_log START WITH 1 INCREMENT BY 1 NOCACHE;

-- 2. Create HOLIDAYS Table
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE holidays CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE TABLE holidays (
    holiday_id   NUMBER PRIMARY KEY,
    holiday_date DATE NOT NULL UNIQUE,
    holiday_name VARCHAR2(100) NOT NULL
);

-- 3. Create AUDIT_LOGS Table
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE audit_logs CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE TABLE audit_logs (
    audit_id      NUMBER PRIMARY KEY,
    db_user       VARCHAR2(50) NOT NULL,
    event_time    TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    table_name    VARCHAR2(50) NOT NULL,
    operation     VARCHAR2(20) NOT NULL,
    result_status VARCHAR2(10) CHECK (result_status IN ('ALLOWED', 'DENIED')) NOT NULL,
    details       VARCHAR2(400)
);

-- 4. Seed HOLIDAYS Table with Upcoming Month Dates
-- Dynamically seeds dates into the upcoming month relative to SYSDATE
INSERT INTO holidays (holiday_id, holiday_date, holiday_name)
VALUES (seq_holidays.NEXTVAL, TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM') + 0, 'Upcoming Month National Holiday 1');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name)
VALUES (seq_holidays.NEXTVAL, TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM') + 14, 'Upcoming Month Civic Celebration');

INSERT INTO holidays (holiday_id, holiday_date, holiday_name)
VALUES (seq_holidays.NEXTVAL, TRUNC(ADD_MONTHS(SYSDATE, 1), 'MM') + 24, 'Upcoming Month Remembrance Day');

COMMIT;

PROMPT Phase VI DDL Tables and Sequences successfully created and seeded.
