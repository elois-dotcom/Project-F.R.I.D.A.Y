/*
==============================================================================
  Script: plsql/procedures/04_p_batch_evaluate_risk_scores.sql
  Description: Batch evaluation procedure utilizing FORALL and BULK COLLECT
==============================================================================
*/
CREATE OR REPLACE PROCEDURE p_batch_evaluate_risk_scores(
    p_out_processed_count OUT NUMBER
) IS
BEGIN
    auth_security_pkg.p_batch_evaluate_risk_scores(
        p_out_processed_count => p_out_processed_count
    );
END p_batch_evaluate_risk_scores;
/
