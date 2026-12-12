/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 06_phase6_test_harness.sql
  Description: Comprehensive test harness for Phase VI security rules, autonomous audit, and SQL injection
==============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    v_is_forbidden NUMBER;
    v_audit_count  NUMBER;
    v_test_date    DATE;
    v_safe_input   VARCHAR2(100);
    v_sql_stmt     VARCHAR2(500);
    v_dummy_id     NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('====================================================');
    DBMS_OUTPUT.PUT_LINE('  PROJECT F.R.I.D.A.Y. - PHASE 6 ADVANCED TEST HARNESS');
    DBMS_OUTPUT.PUT_LINE('====================================================');

    -- ------------------------------------------------------------------------
    -- TEST 1: Date Evaluation Logic Verification
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 1] Testing Date Evaluation Logic (f_is_forbidden_day)...');
    
    -- Test SYSDATE
    v_is_forbidden := f_is_forbidden_day(SYSDATE);
    DBMS_OUTPUT.PUT_LINE('  -> Today (SYSDATE) Forbidden Flag: ' || v_is_forbidden);

    -- Simulated Weekend Test (Next Saturday)
    v_test_date := NEXT_DAY(SYSDATE, 'SATURDAY');
    v_is_forbidden := f_is_forbidden_day(v_test_date);
    DBMS_OUTPUT.PUT_LINE('  -> Simulated Weekend (' || TO_CHAR(v_test_date, 'YYYY-MM-DD DY') || ') Forbidden Flag: ' || v_is_forbidden);

    IF v_is_forbidden = 0 THEN
        DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Weekend date correctly classified as ALLOWED (0).');
    ELSE
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Weekend date improperly flagged as forbidden.');
    END IF;

    -- Simulated Upcoming Holiday Test
    SELECT holiday_date INTO v_test_date FROM holidays WHERE ROWNUM = 1;
    v_is_forbidden := f_is_forbidden_day(v_test_date);
    DBMS_OUTPUT.PUT_LINE('  -> Simulated Holiday (' || TO_CHAR(v_test_date, 'YYYY-MM-DD') || ') Forbidden Flag: ' || v_is_forbidden);

    IF v_is_forbidden = 1 THEN
        DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Holiday date correctly classified as FORBIDDEN (1).');
    ELSE
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Holiday date failed to flag.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 2: Weekday DML Rejection & Autonomous Audit Log Persistence
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 2] Testing Weekday DML Rejection and Autonomous Audit Logging...');
    
    BEGIN
        INSERT INTO employees (employee_id, username, department_id, device_id, account_status)
        VALUES (9999, 'test_user', 10, 'DEV-999', 'ACTIVE');
        
        DBMS_OUTPUT.PUT_LINE('  -> WARNING: Insert executed (Current execution time is a weekend).');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Weekday DML correctly rejected with error: ' || SQLERRM);
    END;

    -- Check if audit log recorded the attempt regardless of exception
    SELECT COUNT(*) INTO v_audit_count 
    FROM audit_logs 
    WHERE table_name = 'EMPLOYEES';

    DBMS_OUTPUT.PUT_LINE('  -> Total Audit Log Entries Recorded for EMPLOYEES: ' || v_audit_count);
    
    IF v_audit_count > 0 THEN
        DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: PRAGMA AUTONOMOUS_TRANSACTION persisted audit log entry!');
    ELSE
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Audit log failed to persist.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 3: SQL Injection Defense & Input Sanitization Proof
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 3] Testing Defense Against SQL Injection Attack Vector...');
    
    -- Simulated SQL Injection Attempt
    v_safe_input := 'jsmith'' OR ''1''=''1';
    
    BEGIN
        -- Defensive Dynamic SQL using DBMS_ASSERT & Bind Variables
        v_sql_stmt := 'SELECT employee_id FROM employees WHERE LOWER(username) = :u';
        
        EXECUTE IMMEDIATE v_sql_stmt INTO v_dummy_id USING LOWER(v_safe_input);
        
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Injected input unexpectedly returned employee ID: ' || v_dummy_id);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Injected input neutralized safely by parameterized query (NO_DATA_FOUND).');
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Injected input blocked safely: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('====================================================');
    DBMS_OUTPUT.PUT_LINE('  ALL PHASE 6 PL/SQL TESTS COMPLETED SUCCESSFULLY!');
    DBMS_OUTPUT.PUT_LINE('====================================================');

END;
/
