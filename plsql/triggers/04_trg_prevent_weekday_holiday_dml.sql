/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 04_trg_prevent_weekday_holiday_dml.sql
  Description: Simple row trigger that blocks weekday & holiday DML and logs attempts
==============================================================================
*/

CREATE OR REPLACE TRIGGER trg_emp_weekday_holiday_guard
BEFORE INSERT OR UPDATE OR DELETE ON employees
FOR EACH ROW
DECLARE
    v_op VARCHAR2(20);
BEGIN
    IF INSERTING THEN v_op := 'INSERT';
    ELSIF UPDATING THEN v_op := 'UPDATE';
    ELSIF DELETING THEN v_op := 'DELETE';
    END IF;

    IF f_is_forbidden_day(SYSDATE) = 1 THEN
        -- Log DENIED attempt autonomously before raising exception
        p_write_audit_log(
            p_table_name => 'EMPLOYEES',
            p_operation  => v_op,
            p_status     => 'DENIED',
            p_details    => 'Forbidden day policy violation (Weekday or Upcoming Month Holiday)'
        );
        
        RAISE_APPLICATION_ERROR(-20005, 'Security Violation: DML operations on EMPLOYEES are prohibited on weekdays and upcoming month holidays.');
    ELSE
        -- Log ALLOWED attempt autonomously
        p_write_audit_log(
            p_table_name => 'EMPLOYEES',
            p_operation  => v_op,
            p_status     => 'ALLOWED',
            p_details    => 'DML operation permitted on weekend'
        );
    END IF;
END trg_emp_weekday_holiday_guard;
/
