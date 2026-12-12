/*
==============================================================================
  Course: INSY 8311 - Database Development with PL/SQL
  Project: Project F.R.I.D.A.Y.
  Phase: Phase VI - Advanced Programming and Auditing
  Script: 03_f_is_forbidden_day.sql
  Description: Function to determine whether a given date is a weekday or upcoming month holiday
==============================================================================
*/

CREATE OR REPLACE FUNCTION f_is_forbidden_day (
    p_check_date IN DATE DEFAULT SYSDATE
) RETURN NUMBER IS
    v_day_of_week VARCHAR2(3);
    v_holiday_cnt NUMBER := 0;
BEGIN
    -- Rule Check 1: Weekday check (Monday through Friday)
    v_day_of_week := UPPER(TO_CHAR(p_check_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH'));
    IF v_day_of_week IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 1; -- Weekday operation is forbidden
    END IF;

    -- Rule Check 2: Upcoming Month Holiday check
    -- Checks if p_check_date exists in HOLIDAYS table within the upcoming month
    SELECT COUNT(*) INTO v_holiday_cnt
    FROM holidays
    WHERE TRUNC(holiday_date) = TRUNC(p_check_date)
      AND holiday_date >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1)
      AND holiday_date <= LAST_DAY(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1));

    IF v_holiday_cnt > 0 THEN
        RETURN 1; -- Public holiday in upcoming month is forbidden
    END IF;

    RETURN 0; -- Operation is allowed (e.g. Weekend non-holiday)
END f_is_forbidden_day;
/
