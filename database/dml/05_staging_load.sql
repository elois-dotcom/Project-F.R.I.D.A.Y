-- ============================================================
-- Name       : MUTABOBA Elois
-- Student ID : 20252SEN241
-- Group      : B
-- Project    : FRIDAY
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 05_staging_load.sql
-- Purpose: Create text-only staging tables, then load the raw CSVs into them.
-- NOTE   : Column ORDER must match your CSV header. Adjust names if your files differ.

DEFINE data_ts = friday_data

-- Every column is VARCHAR2 so no row is rejected during the load.
CREATE TABLE stg_employees_raw (
  device_id  VARCHAR2(200),
  username   VARCHAR2(200),
  department VARCHAR2(200),
  office     VARCHAR2(200)
) TABLESPACE &data_ts;

CREATE TABLE stg_auth_logs_raw (
  username       VARCHAR2(200),
  login_date     VARCHAR2(200),
  login_time     VARCHAR2(200),
  country        VARCHAR2(200),
  ip_address     VARCHAR2(200),
  success_status VARCHAR2(200)
) TABLESPACE &data_ts;

-- LOAD (choose one):
--  A) SQL Developer: right-click table > Import Data > pick the CSV,
--     tick "Header", map every column as VARCHAR2.
--       data/raw/employees_raw.csv -> STG_EMPLOYEES_RAW
--       data/raw/auth_logs_raw.csv -> STG_AUTH_LOGS_RAW
--  B) SQL*Loader control file, e.g. auth_logs.ctl:
--       LOAD DATA INFILE 'auth_logs_raw.csv' APPEND INTO TABLE stg_auth_logs_raw
--       FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' TRAILING NULLCOLS
--       (username, login_date, login_time, country, ip_address, success_status)



-- CHECK after loading (expected: 20 and 527)
COMMIT;
SELECT 'stg_employees_raw' AS tbl, COUNT(*) AS row_count FROM stg_employees_raw
UNION ALL
SELECT 'stg_auth_logs_raw', COUNT(*) FROM stg_auth_logs_raw;



SELECT tablespace_name FROM dba_tablespaces;