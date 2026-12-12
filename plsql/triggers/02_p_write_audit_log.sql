/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 02_p_write_audit_log.sql
  Description: Autonomous procedure to record audit logs independently of caller transaction
==============================================================================
*/

CREATE OR REPLACE PROCEDURE p_write_audit_log (
    p_table_name    IN VARCHAR2,
    p_operation     IN VARCHAR2,
    p_status        IN VARCHAR2,
    p_details       IN VARCHAR2
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO audit_logs (
        audit_id,
        db_user,
        event_time,
        table_name,
        operation,
        result_status,
        details
    ) VALUES (
        seq_audit_log.NEXTVAL,
        USER,
        SYSTIMESTAMP,
        UPPER(p_table_name),
        UPPER(p_operation),
        UPPER(p_status),
        p_details
    );

    COMMIT; -- Autonomous commit ensures log persists even if main transaction rolls back
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK; -- Protects main transaction from audit writing failures
END p_write_audit_log;
/
