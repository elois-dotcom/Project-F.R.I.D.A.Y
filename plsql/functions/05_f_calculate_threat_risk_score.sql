/*
==============================================================================
  Script: plsql/functions/05_f_calculate_threat_risk_score.sql
  Description: Standalone calculation function for threat risk scoring
==============================================================================
*/
CREATE OR REPLACE FUNCTION f_calculate_threat_risk_score(
    p_employee_id   IN EMPLOYEES.employee_id%TYPE,
    p_ip_address    IN AUTH_LOGS.ip_address%TYPE,
    p_country       IN AUTH_LOGS.country%TYPE,
    p_success_flag  IN AUTH_LOGS.success_flag%TYPE
) RETURN NUMBER IS
BEGIN
    RETURN auth_security_pkg.f_calculate_threat_risk_score(
        p_employee_id   => p_employee_id,
        p_ip_address    => p_ip_address,
        p_country       => p_country,
        p_success_flag  => p_success_flag
    );
END f_calculate_threat_risk_score;
/
