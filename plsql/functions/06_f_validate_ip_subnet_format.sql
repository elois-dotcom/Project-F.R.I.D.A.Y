/*
==============================================================================
  Script: plsql/functions/06_f_validate_ip_subnet_format.sql
  Description: Standalone IPv4 validation function
==============================================================================
*/
CREATE OR REPLACE FUNCTION f_validate_ip_subnet_format(
    p_ip_address IN VARCHAR2
) RETURN NUMBER IS
BEGIN
    IF auth_security_pkg.f_validate_ip_subnet_format(p_ip_address) THEN
        RETURN 1;
    ELSE
        RETURN 0;
    END IF;
END f_validate_ip_subnet_format;
/
