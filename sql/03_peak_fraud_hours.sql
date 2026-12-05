-- 03_peak_fraud_hours.sql (MySQL 8)
WITH overall AS (
    SELECT CAST(SUM(is_fraud) AS DECIMAL(18,8)) / COUNT(*) AS p0
    FROM fraud_txn
),
by_hour AS (
    SELECT hour_of_day,
           COUNT(*)                                          AS n,
           SUM(is_fraud)                                     AS frauds,
           CAST(SUM(is_fraud) AS DECIMAL(18,8)) / COUNT(*)   AS p_hat,
           SUM(CASE WHEN is_fraud = 1 THEN amount END)       AS fraud_loss,
           AVG(fraud_probability)                            AS avg_model_probability
    FROM fraud_txn
    GROUP BY hour_of_day
),
tested AS (
    SELECT h.*,
           o.p0,
           (h.p_hat - o.p0) / SQRT(o.p0 * (1 - o.p0) / h.n) AS z_score
    FROM by_hour h CROSS JOIN overall o
)
SELECT hour_of_day,
       n                                         AS transactions,
       frauds,
       ROUND(p_hat * 100, 4)                     AS fraud_rate_pct,
       ROUND(p_hat / p0, 2)                      AS lift_vs_overall,
       ROUND(z_score, 2)                         AS z_score,
       CASE WHEN z_score >  3.08 THEN 'Elevated (Bonferroni)'
            WHEN z_score >  1.96 THEN 'Elevated (95%)'
            WHEN z_score < -1.96 THEN 'Below normal'
            ELSE 'Within normal range' END       AS significance,
       ROUND(COALESCE(fraud_loss, 0), 2)         AS fraud_loss,
       ROUND(avg_model_probability, 6)           AS avg_model_probability,
       RANK() OVER (ORDER BY p_hat DESC)                       AS rate_rank,
       RANK() OVER (ORDER BY fraud_loss IS NULL, fraud_loss DESC) AS loss_rank
FROM tested
ORDER BY hour_of_day;