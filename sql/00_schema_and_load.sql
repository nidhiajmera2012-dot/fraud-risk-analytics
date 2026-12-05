-- 00_schema_and_load.sql (MySQL 8)
CREATE DATABASE IF NOT EXISTS fraud_db;
USE fraud_db;

DROP TABLE IF EXISTS fraud_txn;
CREATE TABLE fraud_txn (
    txn_id             BIGINT        PRIMARY KEY,
    time_seconds       INT           NOT NULL,
    day_index          SMALLINT      NOT NULL,
    hour_index         SMALLINT      NOT NULL CHECK (hour_index BETWEEN 0 AND 47),
    hour_of_day        SMALLINT      NOT NULL CHECK (hour_of_day BETWEEN 0 AND 23),
    amount             DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
    risk_segment       VARCHAR(10)   NOT NULL,
    is_fraud           SMALLINT      NOT NULL CHECK (is_fraud IN (0, 1)),
    fraud_probability  DECIMAL(8,6)  NOT NULL CHECK (fraud_probability BETWEEN 0 AND 1),
    risk_score         DECIMAL(6,2)  NOT NULL
);

DROP TABLE IF EXISTS segment_profile;
CREATE TABLE segment_profile (
    risk_segment           VARCHAR(10) PRIMARY KEY,
    txn_count              INT,
    fraud_count            INT,
    total_amount           DECIMAL(14,2),
    avg_amount             DECIMAL(12,4),
    fraud_loss             DECIMAL(14,2),
    avg_fraud_probability  DECIMAL(10,6),
    fraud_rate             DECIMAL(10,6),
    risk_lift              DECIMAL(10,4),
    risk_tier              VARCHAR(10)
);

LOAD DATA LOCAL INFILE 'data/processed/transactions_scored.csv'
INTO TABLE fraud_txn
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/processed/segment_profile.csv'
INTO TABLE segment_profile
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

CREATE INDEX idx_txn_segment_hour ON fraud_txn (risk_segment, hour_index);
CREATE INDEX idx_txn_hour_of_day  ON fraud_txn (hour_of_day);
CREATE INDEX idx_txn_probability  ON fraud_txn (fraud_probability);
ANALYZE TABLE fraud_txn;

-- Reconciliation: must equal the golden numbers
SELECT COUNT(*)                                       AS transactions,
       SUM(is_fraud)                                  AS fraud_count,
       SUM(CASE WHEN is_fraud = 1 THEN amount END)    AS total_fraud_loss
FROM fraud_txn;

SELECT COUNT(*) AS segments,
       SUM(txn_count) AS txns,
       SUM(fraud_count) AS frauds,
       ROUND(SUM(fraud_loss), 2) AS fraud_loss
FROM segment_profile;

SELECT risk_tier, COUNT(*) FROM segment_profile GROUP BY risk_tier;

SELECT risk_segment, txn_count, fraud_count, fraud_rate, risk_lift, risk_tier
FROM segment_profile ORDER BY fraud_rate DESC LIMIT 5;