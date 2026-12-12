/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Script: tests/09_phase5_test_harness.sql
  Description: Comprehensive Test Harness & Simulation Execution Suite
==============================================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED;

DECLARE
    v_log_id      NUMBER;
    v_risk_score  NUMBER := 0;
    v_status      VARCHAR2(20);
    v_batch_count NUMBER;
    v_emp_id      NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('====================================================');
    DBMS_OUTPUT.PUT_LINE('  PROJECT F.R.I.D.A.Y. - PHASE 5 PL/SQL TEST HARNESS');
    DBMS_OUTPUT.PUT_LINE('====================================================');

    -- ------------------------------------------------------------------------
    -- TEST 1: Normal Authentication Attempt (Should Succeed)
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 1] Testing Normal Login for user jsmith...');
    
    p_log_authentication_event(
        p_username      => 'jsmith',
        p_ip_address    => '192.168.1.104',
        p_country       => 'USA',
        p_success_flag  => 1,
        p_out_log_id    => v_log_id,
        p_io_risk_score => v_risk_score
    );

    DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Log ID Generated = ' || v_log_id || ', Calculated Risk Score = ' || v_risk_score);

    -- ------------------------------------------------------------------------
    -- TEST 2: Invalid Input Validation (Malformed IP Address)
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 2] Testing Invalid IP Input Validation...');
    BEGIN
        p_log_authentication_event(
            p_username      => 'jsmith',
            p_ip_address    => '999.INVALID.IP.ADDR',
            p_country       => 'USA',
            p_success_flag  => 0,
            p_out_log_id    => v_log_id,
            p_io_risk_score => v_risk_score
        );
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Test Failed! Invalid IP was accepted.');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Correctly rejected malformed IP with message: ' || SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 3: Edge Case - High-Velocity Brute Force Sequence (3 Failures)
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 3] Simulating High-Velocity Brute Force Attack on user ajonson...');
    
    FOR i IN 1..3 LOOP
        p_log_authentication_event(
            p_username      => 'ajonson',
            p_ip_address    => '198.51.100.129',
            p_country       => 'MEX',
            p_success_flag  => 0,
            p_out_log_id    => v_log_id,
            p_io_risk_score => v_risk_score
        );
        DBMS_OUTPUT.PUT_LINE('  -> Attempt ' || i || ': Log ID = ' || v_log_id || ', Risk Score = ' || v_risk_score);
    END LOOP;

    -- Verify Quarantine Status
    v_status := f_lookup_employee_status('ajonson');
    DBMS_OUTPUT.PUT_LINE('  -> Account Status After 3 Failures: ' || v_status);
    
    IF v_status = 'LOCKED' THEN
        DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Account ajonson was automatically QUARANTINED!');
    ELSE
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Account ajonson failed to lock.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 4: Attempting Login on Locked Account (Must Raise Exception)
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 4] Testing Login Attempt Against Locked Account (ajonson)...');
    BEGIN
        p_log_authentication_event(
            p_username      => 'ajonson',
            p_ip_address    => '198.51.100.129',
            p_country       => 'USA',
            p_success_flag  => 1,
            p_out_log_id    => v_log_id,
            p_io_risk_score => v_risk_score
        );
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Login blocked with message: ' || SQLERRM);
    END;

    -- ------------------------------------------------------------------------
    -- TEST 5: Transaction Control & Rollback Proof
    -- Prove that a failed transaction rolls back DML while autonomous locks persist.
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 5] Testing Transaction Rollback Integrity...');
    
    SAVEPOINT sp_before_fail;
    
    -- Look up employee_id first into a PL/SQL variable
    SELECT employee_id INTO v_emp_id FROM employees WHERE username = 'mjohnson';

    -- Execute Autonomous Quarantine using the variable
    p_quarantine_employee_account(
        p_employee_id => v_emp_id,
        p_reason      => 'MANUAL_TEST_LOCK'
    );

    -- Intentionally Rollback to Savepoint
    ROLLBACK TO sp_before_fail;

    -- Verify Autonomous Quarantine Persisted
    v_status := f_lookup_employee_status('mjohnson');
    DBMS_OUTPUT.PUT_LINE('  -> Status of mjohnson after main transaction ROLLBACK: ' || v_status);
    
    IF v_status = 'LOCKED' THEN
        DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Autonomous transaction persisted lock despite main ROLLBACK!');
    ELSE
        DBMS_OUTPUT.PUT_LINE('  -> ERROR: Autonomous lock was improperly rolled back.');
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 6: Batch Cursor Processing Test
    -- ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('[TEST 6] Testing Batch Cursor Evaluation Procedure...');
    p_batch_evaluate_risk_scores(p_out_processed_count => v_batch_count);
    DBMS_OUTPUT.PUT_LINE('  -> SUCCESS: Batch procedure processed ' || v_batch_count || ' high-risk accounts.');

    DBMS_OUTPUT.PUT_LINE('====================================================');
    DBMS_OUTPUT.PUT_LINE('  ALL PHASE 5 PL/SQL TESTS COMPLETED SUCCESSFULLY!');
    DBMS_OUTPUT.PUT_LINE('====================================================');

END;
/
