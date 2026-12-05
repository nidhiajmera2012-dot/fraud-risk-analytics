-- 01_rolling_fraud_rate.sql (MySQL 8)
WITH segment_hour AS (
    SELECT risk_segment,
           hour_index,
           COUNT(*)      AS txn_count,
           SUM(is_fraud) AS fraud_count,
           SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS fraud_amount
    FROM fraud_txn
    GROUP BY risk_segment, hour_index
)
SELECT risk_segment,
       hour_index,
       hour_index % 24                                                AS hour_of_day,
       txn_count,
       fraud_count,
       ROUND(CAST(fraud_count AS DECIMAL(18,8)) / txn_count, 6)       AS hourly_fraud_rate,
       SUM(txn_count)   OVER w3                                       AS txn_3h,
       SUM(fraud_count) OVER w3                                       AS fraud_3h,
       ROUND(CAST(SUM(fraud_count) OVER w3 AS DECIMAL(18,8))
             / NULLIF(SUM(txn_count) OVER w3, 0), 6)                  AS rolling_3h_fraud_rate,
       ROUND(AVG(CAST(fraud_count AS DECIMAL(18,8)) / txn_count) OVER w3, 6)
                                                                      AS rolling_3h_avg_of_rates,
       SUM(fraud_amount) OVER w3                                      AS fraud_loss_3h
FROM segment_hour
WINDOW w3 AS (
    PARTITION BY risk_segment
    ORDER BY hour_index
    RANGE BETWEEN 2 PRECEDING AND CURRENT ROW
)
ORDER BY risk_segment, hour_index;