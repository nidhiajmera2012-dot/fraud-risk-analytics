-- 02b_volume_spike_30day_production.sql (MySQL 8)
-- Production version: requires txn_ts (TIMESTAMP) and merchant_id columns.
WITH daily AS (
    SELECT merchant_id,
           DATE(txn_ts) AS txn_date,
           COUNT(*)     AS txn_count
    FROM transactions
    WHERE txn_ts >= CURRENT_DATE - INTERVAL 45 DAY
    GROUP BY merchant_id, DATE(txn_ts)
),
baseline AS (
    SELECT d.*,
           AVG(txn_count) OVER (PARTITION BY merchant_id ORDER BY txn_date
                                RANGE BETWEEN INTERVAL 30 DAY PRECEDING
                                          AND INTERVAL 1 DAY  PRECEDING) AS avg_30d,
           COUNT(*)       OVER (PARTITION BY merchant_id ORDER BY txn_date
                                RANGE BETWEEN INTERVAL 30 DAY PRECEDING
                                          AND INTERVAL 1 DAY  PRECEDING) AS active_days_30d
    FROM daily d
)
SELECT merchant_id, txn_date, txn_count,
       ROUND(avg_30d, 1)                               AS avg_30d,
       ROUND((txn_count - avg_30d) / avg_30d * 100, 1) AS pct_over_baseline
FROM baseline
WHERE active_days_30d >= 14
  AND txn_count >= 4 * avg_30d
  AND txn_date = CURRENT_DATE - INTERVAL 1 DAY
ORDER BY pct_over_baseline DESC;