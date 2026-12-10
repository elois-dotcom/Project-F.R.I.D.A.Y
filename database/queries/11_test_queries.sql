-- ============================================================
-- Name       : mutaboba elois
-- Student ID : 20252sen241
-- Group      : B/
-- Project    : friday
-- Course     : INSY 8311 - Database Development with PL/SQL (Phase IV)
-- ============================================================
-- Script : 11_test_queries.sql
-- Purpose: Query every view and show the results (screenshot each one).
SHOW CON_NAME

SELECT * FROM vw_auth_report            FETCH FIRST 15 ROWS ONLY;   -- reporting view (3-table join)
SELECT * FROM vw_daily_login_summary    ORDER BY login_day;          -- summary view (GROUP BY day)
SELECT * FROM vw_employee_risk_summary  ORDER BY failed_logins DESC; -- summary view (GROUP BY employee)
SELECT * FROM vw_active_employees;                                    -- protected view (CHECK OPTION)

-- Join + GROUP BY + subquery examples are in database/tests/10_validation.sql
