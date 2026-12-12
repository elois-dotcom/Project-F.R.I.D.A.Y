/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Script: plsql/analytics/08_window_function_threat_analysis.sql
  Description: Window Functions & Analytical Threat Intelligence Queries
==============================================================================
*/

-- ============================================================================
-- QUERY 1: Departmental Threat Ranking (ROW_NUMBER & DENSE_RANK)
-- Business Question: Which employees represent the highest threat risk within each department?
-- Decision Impact: SOC Analysts prioritize investigation on top-ranked departmental users.
-- ============================================================================
SELECT 
    d.department_name,
    e.username,
    COUNT(l.log_id) AS total_attempts,
    SUM(CASE WHEN l.success_flag = 0 THEN 1 ELSE 0 END) AS failed_attempts,
    DENSE_RANK() OVER (
        PARTITION BY d.department_id 
        ORDER BY SUM(CASE WHEN l.success_flag = 0 THEN 1 ELSE 0 END) DESC
    ) AS dept_threat_rank
FROM employees e
JOIN departments d ON e.department_id = d.department_id
LEFT JOIN auth_logs l ON e.employee_id = l.employee_id
GROUP BY d.department_name, d.department_id, e.username
ORDER BY d.department_name, dept_threat_rank;


-- ============================================================================
-- QUERY 2: High-Velocity Attack Velocity Tracking (LAG / LEAD)
-- Business Question: What is the elapsed time (in seconds) between consecutive failed logins for each user?
-- Decision Impact: Identifies automated botnet script attacks operating at sub-second speeds.
-- ============================================================================
SELECT 
    employee_id,
    login_timestamp,
    success_flag,
    LAG(login_timestamp, 1) OVER (
        PARTITION BY employee_id 
        ORDER BY login_timestamp
    ) AS previous_attempt_time,
    ROUND(
        (EXTRACT(DAY FROM (login_timestamp - LAG(login_timestamp, 1) OVER (PARTITION BY employee_id ORDER BY login_timestamp))) * 86400) +
        (EXTRACT(HOUR FROM (login_timestamp - LAG(login_timestamp, 1) OVER (PARTITION BY employee_id ORDER BY login_timestamp))) * 3600) +
        (EXTRACT(MINUTE FROM (login_timestamp - LAG(login_timestamp, 1) OVER (PARTITION BY employee_id ORDER BY login_timestamp))) * 60) +
        (EXTRACT(SECOND FROM (login_timestamp - LAG(login_timestamp, 1) OVER (PARTITION BY employee_id ORDER BY login_timestamp)))),
        2
    ) AS seconds_since_last_attempt
FROM auth_logs
WHERE success_flag = 0
ORDER BY employee_id, login_timestamp;


-- ============================================================================
-- QUERY 3: Rolling 5-Minute Sliding Window Failure Sum (SUM OVER RANGE)
-- Business Question: What is the cumulative count of failed logins within a sliding 5-minute window for each event?
-- Decision Impact: Validates that the automated quarantine threshold triggered accurately at attempt #3.
-- ============================================================================
SELECT 
    log_id,
    employee_id,
    login_timestamp,
    success_flag,
    COUNT(CASE WHEN success_flag = 0 THEN 1 END) OVER (
        PARTITION BY employee_id 
        ORDER BY login_timestamp 
        RANGE BETWEEN INTERVAL '5' MINUTE PRECEDING AND CURRENT ROW
    ) AS rolling_5min_failure_count
FROM auth_logs
ORDER BY employee_id, login_timestamp;


-- ============================================================================
-- QUERY 4: Departmental Failure Baseline Comparison (AVG OVER PARTITION)
-- Business Question: How does an individual employee's failure rate compare against their department's baseline average?
-- Decision Impact: Detects anomalous user spikes relative to peer group norms.
-- ============================================================================
WITH user_stats AS (
    SELECT 
        e.employee_id,
        e.username,
        e.department_id,
        COUNT(l.log_id) AS total_user_fails
    FROM employees e
    JOIN auth_logs l ON e.employee_id = l.employee_id
    WHERE l.success_flag = 0
    GROUP BY e.employee_id, e.username, e.department_id
)
SELECT 
    u.username,
    d.department_name,
    u.total_user_fails,
    ROUND(AVG(u.total_user_fails) OVER (PARTITION BY u.department_id), 2) AS dept_avg_fails,
    ROUND(u.total_user_fails - AVG(u.total_user_fails) OVER (PARTITION BY u.department_id), 2) AS variance_from_baseline
FROM user_stats u
JOIN departments d ON u.department_id = d.department_id
ORDER BY variance_from_baseline DESC;
