-- 04_reporting_views.sql (MySQL 8)
USE fraud_db;

CREATE OR REPLACE VIEW vw_segment_hour_rolling AS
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
       hour_index % 24                                           AS hour_of_day,
       txn_count,
       fraud_count,
       ROUND(CAST(fraud_count AS DECIMAL(18,8)) / txn_count, 6)  AS hourly_fraud_rate,
       SUM(txn_count)   OVER w3                                  AS txn_3h,
       SUM(fraud_count) OVER w3                                  AS fraud_3h,
       ROUND(CAST(SUM(fraud_count) OVER w3 AS DECIMAL(18,8))
             / NULLIF(SUM(txn_count) OVER w3, 0), 6)             AS rolling_3h_fraud_rate,
       ROUND(AVG(CAST(fraud_count AS DECIMAL(18,8)) / txn_count) OVER w3, 6)
                                                                 AS rolling_3h_avg_of_rates,
       SUM(fraud_amount) OVER w3                                 AS fraud_loss_3h
FROM segment_hour
WINDOW w3 AS (
    PARTITION BY risk_segment
    ORDER BY hour_index
    RANGE BETWEEN 2 PRECEDING AND CURRENT ROW
)
ORDER BY risk_segment, hour_index;

CREATE OR REPLACE VIEW vw_fraud_txn_bi AS
SELECT t.*, s.risk_tier, s.fraud_rate AS segment_fraud_rate
FROM fraud_txn t
JOIN segment_profile s USING (risk_segment);


CREATE OR REPLACE VIEW vw_volume_spikes AS
-- 02_volume_spike_detection.sql (MySQL 8)
WITH RECURSIVE hrs AS (
    SELECT 0 AS hour_index
    UNION ALL
    SELECT hour_index + 1 FROM hrs WHERE hour_index < 47
),
params AS (
    SELECT 4.0 AS spike_multiplier,
           24  AS baseline_hours,
           12  AS min_history_hours,
           20  AS min_volume
),
grid AS (
    SELECT s.risk_segment, h.hour_index
    FROM (SELECT DISTINCT risk_segment FROM fraud_txn) s
    CROSS JOIN hrs h
),
hourly_volume AS (
    SELECT g.risk_segment,
           g.hour_index,
           COUNT(t.txn_id)               AS txn_count,
           COALESCE(SUM(t.is_fraud), 0)  AS fraud_count,
           COALESCE(SUM(t.amount), 0)    AS txn_amount
    FROM grid g
    LEFT JOIN fraud_txn t
           ON t.risk_segment = g.risk_segment
          AND t.hour_index   = g.hour_index
    GROUP BY g.risk_segment, g.hour_index
),
baseline AS (
    SELECT hv.*,
           AVG(txn_count) OVER (PARTITION BY risk_segment ORDER BY hour_index
                                ROWS BETWEEN 24 PRECEDING AND 1 PRECEDING) AS baseline_avg,
           COUNT(*)       OVER (PARTITION BY risk_segment ORDER BY hour_index
                                ROWS BETWEEN 24 PRECEDING AND 1 PRECEDING) AS history_hours,
           LAG(txn_count, 24) OVER (PARTITION BY risk_segment
                                    ORDER BY hour_index)                    AS same_hour_prev_day
    FROM hourly_volume hv
),
scored AS (
    SELECT b.*,
           ROUND(b.txn_count / NULLIF(b.baseline_avg, 0), 2)                          AS spike_ratio,
           ROUND((b.txn_count - b.baseline_avg) / NULLIF(b.baseline_avg, 0) * 100, 1) AS pct_change
    FROM baseline b
)
SELECT s.risk_segment,
       s.hour_index,
       s.hour_index % 24         AS hour_of_day,
       s.txn_count,
       ROUND(s.baseline_avg, 1)  AS baseline_avg,
       s.spike_ratio,
       s.pct_change,
       s.same_hour_prev_day,
       s.fraud_count,
       sp.risk_tier,
       CASE WHEN s.same_hour_prev_day IS NOT NULL
             AND s.txn_count >= p.spike_multiplier * s.same_hour_prev_day
            THEN 'Spike vs baseline AND vs same hour yesterday'
            ELSE 'Spike vs baseline only' END AS spike_type
FROM scored s
CROSS JOIN params p
LEFT JOIN segment_profile sp ON sp.risk_segment = s.risk_segment
WHERE s.history_hours >= p.min_history_hours
  AND s.txn_count     >= p.min_volume
  AND s.spike_ratio   >= p.spike_multiplier
ORDER BY s.spike_ratio DESC;
;

CREATE OR REPLACE VIEW vw_peak_fraud_hours AS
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
;

CREATE OR REPLACE VIEW vw_fraud_txn_bi AS
SELECT t.*, s.risk_tier, s.fraud_rate AS segment_fraud_rate
FROM fraud_txn t
JOIN segment_profile s USING (risk_segment);


