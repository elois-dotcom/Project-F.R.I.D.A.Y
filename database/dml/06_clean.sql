-- ============================================================
-- Name       : MUTABOBA Elois
-- Student ID : 20252SEN241
-- Group      : B
-- Project    : friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 06_clean.sql
-- Purpose: Clean staging data and record how many rows each step changed.
SET SERVEROUTPUT ON

DECLARE
  v NUMBER;
BEGIN
  -- Step 1: trim spaces (and stray carriage returns from CSV) in every column
  UPDATE stg_employees_raw
     SET device_id  = TRIM(REPLACE(device_id,  CHR(13))),
         username   = TRIM(REPLACE(username,   CHR(13))),
         department = TRIM(REPLACE(department, CHR(13))),
         office     = TRIM(REPLACE(office,     CHR(13)))
   WHERE device_id  <> TRIM(REPLACE(device_id,  CHR(13)))
      OR username   <> TRIM(REPLACE(username,   CHR(13)))
      OR department <> TRIM(REPLACE(department, CHR(13)))
      OR office     <> TRIM(REPLACE(office,     CHR(13)));
  DBMS_OUTPUT.PUT_LINE('1a. employees trimmed        : ' || SQL%ROWCOUNT);

  UPDATE stg_auth_logs_raw
     SET username       = TRIM(REPLACE(username,       CHR(13))),
         login_date     = TRIM(REPLACE(login_date,     CHR(13))),
         login_time     = TRIM(REPLACE(login_time,     CHR(13))),
         country        = TRIM(REPLACE(country,        CHR(13))),
         ip_address     = TRIM(REPLACE(ip_address,     CHR(13))),
         success_status = TRIM(REPLACE(success_status, CHR(13)))
   WHERE username       <> TRIM(REPLACE(username,       CHR(13)))
      OR login_date     <> TRIM(REPLACE(login_date,     CHR(13)))
      OR login_time     <> TRIM(REPLACE(login_time,     CHR(13)))
      OR country        <> TRIM(REPLACE(country,        CHR(13)))
      OR ip_address     <> TRIM(REPLACE(ip_address,     CHR(13)))
      OR success_status <> TRIM(REPLACE(success_status, CHR(13)));
  DBMS_OUTPUT.PUT_LINE('1b. auth_logs trimmed        : ' || SQL%ROWCOUNT);

  -- Step 2: usernames to lower case in both tables so they join
  UPDATE stg_employees_raw SET username = LOWER(username) WHERE username <> LOWER(username);
  DBMS_OUTPUT.PUT_LINE('2a. employee usernames lower : ' || SQL%ROWCOUNT);
  UPDATE stg_auth_logs_raw SET username = LOWER(username) WHERE username <> LOWER(username);
  DBMS_OUTPUT.PUT_LINE('2b. log usernames lower      : ' || SQL%ROWCOUNT);

  -- Step 3: merge office spelling variants into one canonical code
  -- 'East-170', 'east 170', 'E170', 'East_170'  ->  'East-170'
  -- (add one WHEN line per other office that has variants in your file)
  UPDATE stg_employees_raw
     SET office = CASE
                    WHEN REGEXP_REPLACE(UPPER(office), '[^A-Z0-9]', '') IN ('EAST170','E170') THEN 'East-170'
                    ELSE office
                  END
   WHERE office <> CASE
                    WHEN REGEXP_REPLACE(UPPER(office), '[^A-Z0-9]', '') IN ('EAST170','E170') THEN 'East-170'
                    ELSE office
                  END;
  DBMS_OUTPUT.PUT_LINE('3.  office variants merged   : ' || SQL%ROWCOUNT);

  -- Step 4: normalise success status text to '1' / '0'
  UPDATE stg_auth_logs_raw
     SET success_status = CASE WHEN UPPER(success_status) IN ('TRUE','1')  THEN '1'
                               WHEN UPPER(success_status) IN ('FALSE','0') THEN '0'
                               ELSE success_status END
   WHERE success_status NOT IN ('1','0');
  DBMS_OUTPUT.PUT_LINE('4.  success flags converted  : ' || SQL%ROWCOUNT);

  -- Step 5: report rows whose date/time/flag would NOT convert (should be 0)
  -- Adjust the date format if your CSV uses another one (e.g. DD/MM/YYYY).
  SELECT COUNT(*) INTO v FROM stg_auth_logs_raw
   WHERE VALIDATE_CONVERSION(login_date || ' ' || login_time AS TIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') = 0
      OR success_status NOT IN ('1','0');
  DBMS_OUTPUT.PUT_LINE('5.  rows that will not convert: ' || v || '  (must be 0 before step 9)');

  -- Step 6: remove exact duplicate rows (keep the first copy)
  DELETE FROM stg_auth_logs_raw
   WHERE ROWID IN (SELECT rid FROM (
           SELECT ROWID AS rid,
                  ROW_NUMBER() OVER (PARTITION BY username, login_date, login_time,
                                     country, ip_address, success_status
                                     ORDER BY ROWID) AS rn
           FROM stg_auth_logs_raw) WHERE rn > 1);
  DBMS_OUTPUT.PUT_LINE('6a. duplicate log rows removed: ' || SQL%ROWCOUNT || '  (expected 12)');

  DELETE FROM stg_employees_raw
   WHERE ROWID IN (SELECT rid FROM (
           SELECT ROWID AS rid,
                  ROW_NUMBER() OVER (PARTITION BY username ORDER BY ROWID) AS rn
           FROM stg_employees_raw) WHERE rn > 1);
  DBMS_OUTPUT.PUT_LINE('6b. duplicate employees removed: ' || SQL%ROWCOUNT);

  COMMIT;
END;
/

SELECT 'stg_employees_raw' AS tbl, COUNT(*) AS rows_after_cleaning FROM stg_employees_raw
UNION ALL
SELECT 'stg_auth_logs_raw', COUNT(*) FROM stg_auth_logs_raw;   -- expected 20 and 515
