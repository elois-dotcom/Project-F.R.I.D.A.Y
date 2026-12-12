/*
==============================================================================
NAME: MUTABOBA Elois 
ID: 20252SEN241
group: B
  Script: plsql/functions/07_f_lookup_employee_status.sql
  Description: Lookup function returning current operational account status
==============================================================================
*/
CREATE OR REPLACE FUNCTION f_lookup_employee_status(
    p_username IN EMPLOYEES.username%TYPE
) RETURN VARCHAR2 IS
    v_status EMPLOYEES.account_status%TYPE;
BEGIN
    SELECT account_status
    INTO v_status
    FROM employees
    WHERE LOWER(username) = LOWER(p_username);

    RETURN v_status;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'NOT_FOUND';
END f_lookup_employee_status;
/
