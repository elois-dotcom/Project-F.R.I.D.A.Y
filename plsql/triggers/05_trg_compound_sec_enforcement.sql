/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 05_trg_compound_sec_enforcement.sql
  Description: Compound trigger demonstrating multi-stage execution & mutating table prevention
==============================================================================
*/

CREATE OR REPLACE TRIGGER trg_cmp_emp_audit_guard
FOR INSERT OR UPDATE OR DELETE ON employees
COMPOUND TRIGGER

    TYPE t_audit_rec IS RECORD (
        emp_id   employees.employee_id%TYPE,
        op_type  VARCHAR2(10),
        status   VARCHAR2(10),
        msg      VARCHAR2(200)
    );
    TYPE t_audit_list IS TABLE OF t_audit_rec;
    v_audit_batch t_audit_list := t_audit_list();

    -- 1. BEFORE STATEMENT: Initialize batch collection
    BEFORE STATEMENT IS
    BEGIN
        v_audit_batch.DELETE;
    END BEFORE STATEMENT;

    -- 2. BEFORE EACH ROW: Individual row validation
    BEFORE EACH ROW IS
    BEGIN
        NULL;
    END BEFORE EACH ROW;

    -- 3. AFTER EACH ROW: Buffer state changes without querying the mutating table
    AFTER EACH ROW IS
        v_idx PLS_INTEGER;
        v_op  VARCHAR2(10);
    BEGIN
        IF INSERTING THEN v_op := 'INSERT';
        ELSIF UPDATING THEN v_op := 'UPDATE';
        ELSIF DELETING THEN v_op := 'DELETE';
        END IF;

        v_audit_batch.EXTEND;
        v_idx := v_audit_batch.LAST;
        v_audit_batch(v_idx).emp_id  := COALESCE(:NEW.employee_id, :OLD.employee_id);
        v_audit_batch(v_idx).op_type := v_op;
        v_audit_batch(v_idx).status  := 'ALLOWED';
        v_audit_batch(v_idx).msg     := 'Compound trigger statement completed';
    END AFTER EACH ROW;

    -- 4. AFTER STATEMENT: Bulk process audit records safely after table mutation ends
    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1..v_audit_batch.COUNT LOOP
            p_write_audit_log(
                p_table_name => 'EMPLOYEES',
                p_operation  => v_audit_batch(i).op_type,
                p_status     => v_audit_batch(i).status,
                p_details    => 'Emp ID: ' || v_audit_batch(i).emp_id || ' - ' || v_audit_batch(i).msg
            );
        END LOOP;
    END AFTER STATEMENT;

END trg_cmp_emp_audit_guard;
/
