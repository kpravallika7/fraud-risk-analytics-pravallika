
-- 00_schema_and_load.sql
-- Visa Fraud Risk Analytics
-- PostgreSQL 15+

DROP TABLE IF EXISTS fraud_txn;
CREATE TABLE fraud_txn (
    txn_id BIGINT PRIMARY KEY,
    time_seconds INTEGER NOT NULL,
    day_index SMALLINT NOT NULL,
    hour_index SMALLINT NOT NULL CHECK (hour_index BETWEEN 0 AND 47),
    hour_of_day SMALLINT NOT NULL CHECK (hour_of_day BETWEEN 0 AND 23),
    amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    risk_segment VARCHAR(10) NOT NULL,
    is_fraud SMALLINT NOT NULL CHECK (is_fraud IN (0, 1)),
    fraud_probability NUMERIC(8,6) NOT NULL
        CHECK (fraud_probability BETWEEN 0 AND 1),
    risk_score NUMERIC(6,2) NOT NULL
);

DROP TABLE IF EXISTS segment_profile;
CREATE TABLE segment_profile (
    risk_segment VARCHAR(10) PRIMARY KEY,
    txn_count INTEGER,
    fraud_count INTEGER,
    total_amount NUMERIC(14,2),
    avg_amount NUMERIC(12,4),
    fraud_loss NUMERIC(14,2),
    avg_fraud_probability NUMERIC(10,6),
    fraud_rate NUMERIC(10,6),
    risk_lift NUMERIC(10,4),
    risk_tier VARCHAR(10)
);

-- Load CSV files using psql client-side COPY
\copy fraud_txn FROM 'data/processed/transactions_scored.csv' WITH (FORMAT csv, HEADER true);
\copy segment_profile FROM 'data/processed/segment_profile.csv' WITH (FORMAT csv, HEADER true);

-- Create indexes
CREATE INDEX idx_txn_segment_hour
ON fraud_txn (risk_segment, hour_index);

CREATE INDEX idx_txn_hour_of_day
ON fraud_txn (hour_of_day);

CREATE INDEX idx_txn_probability
ON fraud_txn (fraud_probability);

ANALYZE fraud_txn;

-- Reconciliation
SELECT
    COUNT(*) AS transactions,
    SUM(is_fraud) AS fraud_count,
    SUM(CASE WHEN is_fraud = 1 THEN amount END) AS total_fraud_loss
FROM fraud_txn;
