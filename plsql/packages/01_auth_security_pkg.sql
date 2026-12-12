/*
==============================================================================
  NAME: MUTABOBA Elois
  ID:20252SEN241
  GROUP: B
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y. (Autonomous Threat & Insider Attack Engine)
  Script: plsql/packages/01_auth_security_pkg.sql
  Description: Package Specification & Body for Core Security Operations
==============================================================================
*/

-- ============================================================================
-- PACKAGE SPECIFICATION
-- ============================================================================
CREATE OR REPLACE PACKAGE auth_security_pkg AS

    -- Configurable System Constants
    c_max_failed_attempts   CONSTANT NUMBER := 3;
    c_rolling_window_mins   CONSTANT NUMBER := 5;
    c_high_risk_threshold   CONSTANT NUMBER := 75;
    c_night_start_hour      CONSTANT NUMBER := 20;
    c_night_end_hour        CONSTANT NUMBER := 6;

    -- Custom Exceptions
    e_unknown_employee      EXCEPTION;
    e_account_locked        EXCEPTION;
    e_invalid_ip_format     EXCEPTION;

    PRAGMA EXCEPTION_INIT(e_unknown_employee, -20001);
    PRAGMA EXCEPTION_INIT(e_account_locked, -20002);
    PRAGMA EXCEPTION_INIT(e_invalid_ip_format, -20003);

    -- Core Procedure: Log Authentication & Process Threat Engine
    PROCEDURE p_log_authentication_event(
        p_username      IN  EMPLOYEES.username%TYPE,
        p_ip_address    IN  AUTH_LOGS.ip_address%TYPE,
        p_country       IN  AUTH_LOGS.country%TYPE,
        p_success_flag  IN  AUTH_LOGS.success_flag%TYPE,
        p_out_log_id    OUT AUTH_LOGS.log_id%TYPE,
        p_io_risk_score IN OUT NUMBER
    );

    -- Core Function: Compute Composite Risk Score (0-100)
    FUNCTION f_calculate_threat_risk_score(
        p_employee_id   IN EMPLOYEES.employee_id%TYPE,
        p_ip_address    IN AUTH_LOGS.ip_address%TYPE,
        p_country       IN AUTH_LOGS.country%TYPE,
        p_success_flag  IN AUTH_LOGS.success_flag%TYPE
    ) RETURN NUMBER;

    -- Core Function: Validate IPv4 Subnet Format
    FUNCTION f_validate_ip_subnet_format(
        p_ip_address IN VARCHAR2
    ) RETURN BOOLEAN;

    -- Core Procedure: Batch Re-evaluate High-Risk Accounts using Cursors & Bulk Collect
    PROCEDURE p_batch_evaluate_risk_scores(
        p_out_processed_count OUT NUMBER
    );

END auth_security_pkg;
/

-- ============================================================================
-- PACKAGE BODY
-- ============================================================================
CREATE OR REPLACE PACKAGE BODY auth_security_pkg AS

    -- Private Helper Function (Encapsulated)
    FUNCTION private_is_after_hours(
        p_timestamp IN TIMESTAMP
    ) RETURN BOOLEAN IS
        v_hour NUMBER;
    BEGIN
        v_hour := TO_NUMBER(TO_CHAR(p_timestamp, 'HH24'));
        IF v_hour >= c_night_start_hour OR v_hour < c_night_end_hour THEN
            RETURN TRUE;
        ELSE
            RETURN FALSE;
        END IF;
    END private_is_after_hours;

    -- Validate IPv4 Format
    FUNCTION f_validate_ip_subnet_format(
        p_ip_address IN VARCHAR2
    ) RETURN BOOLEAN IS
        v_pattern VARCHAR2(100) := '^([0-9]{1,3}\.){3}[0-9]{1,3}$';
    BEGIN
        IF p_ip_address IS NULL THEN
            RETURN FALSE;
        END IF;
        
        IF REGEXP_LIKE(p_ip_address, v_pattern) THEN
            RETURN TRUE;
        ELSE
            RETURN FALSE;
        END IF;
    END f_validate_ip_subnet_format;

    -- Calculate Threat Risk Score (0 - 100)
    FUNCTION f_calculate_threat_risk_score(
        p_employee_id   IN EMPLOYEES.employee_id%TYPE,
        p_ip_address    IN AUTH_LOGS.ip_address%TYPE,
        p_country       IN AUTH_LOGS.country%TYPE,
        p_success_flag  IN AUTH_LOGS.success_flag%TYPE
    ) RETURN NUMBER IS
        v_score          NUMBER := 0;
        v_recent_failures NUMBER := 0;
        v_emp_dept       DEPARTMENTS.department_name%TYPE;
    BEGIN
        -- Vector 1: Failed Password Attempt Base Penalty
        IF p_success_flag = 0 THEN
            v_score := v_score + 35;
        END IF;

        -- Vector 2: Rolling 5-Minute Failure Velocity
        SELECT COUNT(*)
        INTO v_recent_failures
        FROM auth_logs
        WHERE employee_id = p_employee_id
          AND success_flag = 0
          AND login_timestamp >= SYSTIMESTAMP - NUMTODSINTERVAL(c_rolling_window_mins, 'MINUTE');

        IF v_recent_failures >= c_max_failed_attempts THEN
            v_score := v_score + 40;
        ELSIF v_recent_failures > 0 THEN
            v_score := v_score + (v_recent_failures * 10);
        END IF;

        -- Vector 3: After-Hours Access Anomaly
        IF private_is_after_hours(SYSTIMESTAMP) THEN
            v_score := v_score + 15;
        END IF;

        -- Vector 4: Foreign Geolocation Anomaly
        IF UPPER(p_country) NOT IN ('USA', 'CAN') THEN
            v_score := v_score + 20;
        END IF;

        -- Cap max score at 100
        IF v_score > 100 THEN
            v_score := 100;
        END IF;

        RETURN v_score;
    END f_calculate_threat_risk_score;

    -- Log Authentication Event & Execute Autonomous Safeguards
    PROCEDURE p_log_authentication_event(
        p_username      IN  EMPLOYEES.username%TYPE,
        p_ip_address    IN  AUTH_LOGS.ip_address%TYPE,
        p_country       IN  AUTH_LOGS.country%TYPE,
        p_success_flag  IN  AUTH_LOGS.success_flag%TYPE,
        p_out_log_id    OUT AUTH_LOGS.log_id%TYPE,
        p_io_risk_score IN OUT NUMBER
    ) IS
        v_emp_id         EMPLOYEES.employee_id%TYPE;
        v_status         EMPLOYEES.account_status%TYPE;
        v_calculated_risk NUMBER := 0;
        v_recent_fails   NUMBER := 0;
    BEGIN
        -- 1. Validate IP Format
        IF NOT f_validate_ip_subnet_format(p_ip_address) THEN
            RAISE_APPLICATION_ERROR(-20003, 'System Error: Supplied IP address format is invalid IPv4.');
        END IF;

        -- 2. Lookup Employee
        BEGIN
            SELECT employee_id, account_status
            INTO v_emp_id, v_status
            FROM employees
            WHERE LOWER(username) = LOWER(p_username);
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20001, 'Authentication Failed: Specified username is not registered.');
        END;

        -- 3. Check Account Lock Status
        IF v_status = 'LOCKED' THEN
            RAISE_APPLICATION_ERROR(-20002, 'Access Denied: Account is currently locked due to security quarantine.');
        END IF;

        -- 4. Insert Authentication Log Record
        INSERT INTO auth_logs (
            log_id, employee_id, login_timestamp, ip_address, country, success_flag
        ) VALUES (
            seq_auth_log.NEXTVAL, v_emp_id, SYSTIMESTAMP, p_ip_address, UPPER(p_country), p_success_flag
        ) RETURNING log_id INTO p_out_log_id;

        -- 5. Calculate Risk Score
        v_calculated_risk := f_calculate_threat_risk_score(v_emp_id, p_ip_address, p_country, p_success_flag);
        p_io_risk_score := v_calculated_risk;

        -- 6. Check Rolling Failure Count for Brute-Force Quarantine
        SELECT COUNT(*)
        INTO v_recent_fails
        FROM auth_logs
        WHERE employee_id = v_emp_id
          AND success_flag = 0
          AND login_timestamp >= SYSTIMESTAMP - NUMTODSINTERVAL(c_rolling_window_mins, 'MINUTE');

        -- 7. Execute Quarantine if Threshold Breached
        IF v_recent_fails >= c_max_failed_attempts OR v_calculated_risk >= c_high_risk_threshold THEN
            
            -- Update Employee Status
            UPDATE employees
            SET account_status = 'LOCKED'
            WHERE employee_id = v_emp_id;

            -- Log Security Alert
            INSERT INTO security_alerts (
                alert_id, employee_id, log_id, alert_type, severity, detected_at
            ) VALUES (
                seq_alerts.NEXTVAL, v_emp_id, p_out_log_id, 'REPEATED_FAILED_LOGINS', 'CRITICAL', SYSTIMESTAMP
            );

            -- Record Quarantine Entry
            INSERT INTO quarantined_accounts (
                quarantine_id, employee_id, reason, locked_at
            ) VALUES (
                seq_quarantine.NEXTVAL, v_emp_id, 'EXCEEDED_MAX_FAILED_LOGINS_OR_HIGH_RISK', SYSTIMESTAMP
            );

        END IF;

    END p_log_authentication_event;

    -- Batch Processing Procedure using Explicit Cursor & BULK COLLECT
    PROCEDURE p_batch_evaluate_risk_scores(
        p_out_processed_count OUT NUMBER
    ) IS
        CURSOR cur_high_risk_users IS
            SELECT e.employee_id, e.username, COUNT(l.log_id) AS fail_count
            FROM employees e
            JOIN auth_logs l ON e.employee_id = l.employee_id
            WHERE l.success_flag = 0
              AND l.login_timestamp >= SYSTIMESTAMP - INTERVAL '1' DAY
            GROUP BY e.employee_id, e.username
            HAVING COUNT(l.log_id) >= c_max_failed_attempts;

        TYPE t_emp_list IS TABLE OF cur_high_risk_users%ROWTYPE;
        v_batch t_emp_list;
    BEGIN
        OPEN cur_high_risk_users;
        FETCH cur_high_risk_users BULK COLLECT INTO v_batch;
        CLOSE cur_high_risk_users;

        p_out_processed_count := v_batch.COUNT;

        FOR i IN 1..v_batch.COUNT LOOP
            -- Generate Alert for Batch Findings
            INSERT INTO security_alerts (
                alert_id, employee_id, log_id, alert_type, severity, detected_at
            ) VALUES (
                seq_alerts.NEXTVAL, v_batch(i).employee_id, NULL, 'BATCH_HIGH_RISK_SUMMARY', 'HIGH', SYSTIMESTAMP
            );
        END LOOP;

    END p_batch_evaluate_risk_scores;

END auth_security_pkg;
/
