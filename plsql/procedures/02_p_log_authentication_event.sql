/*
==============================================================================
  Script: plsql/procedures/02_p_log_authentication_event.sql
  Description: Standalone wrapper procedure for logging authentication events
==============================================================================
*/
CREATE OR REPLACE PROCEDURE p_log_authentication_event(
    p_username      IN  EMPLOYEES.username%TYPE,
    p_ip_address    IN  AUTH_LOGS.ip_address%TYPE,
    p_country       IN  AUTH_LOGS.country%TYPE,
    p_success_flag  IN  AUTH_LOGS.success_flag%TYPE,
    p_out_log_id    OUT AUTH_LOGS.log_id%TYPE,
    p_io_risk_score IN OUT NUMBER
) IS
BEGIN
    auth_security_pkg.p_log_authentication_event(
        p_username      => p_username,
        p_ip_address    => p_ip_address,
        p_country       => p_country,
        p_success_flag  => p_success_flag,
        p_out_log_id    => p_out_log_id,
        p_io_risk_score => p_io_risk_score
    );
END p_log_authentication_event;
/
