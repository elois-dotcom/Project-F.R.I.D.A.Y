/*
==============================================================================
  Script: plsql/procedures/03_p_quarantine_employee_account.sql
  Description: Autonomous quarantine procedure that commits locks independently
==============================================================================
*/



CREATE OR REPLACE PROCEDURE p_quarantine_employee_account(
    p_employee_id IN EMPLOYEES.employee_id%TYPE,
    p_reason      IN VARCHAR2
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    -- 1. Lock Employee Account
    UPDATE employees
    SET account_status = 'LOCKED'
    WHERE employee_id = p_employee_id;

    -- 2. Write Quarantine Audit Entry
    INSERT INTO quarantined_accounts (
        quarantine_id, employee_id, reason, locked_at
    ) VALUES (
        seq_quarantine.NEXTVAL, p_employee_id, p_reason, SYSTIMESTAMP
    );

    -- 3. Commit Autonomous Transaction
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END p_quarantine_employee_account;
/
