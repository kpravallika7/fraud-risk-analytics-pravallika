
-- 04_reporting_views.sql
-- Reporting View 1: 3-hour rolling fraud rate by segment

CREATE OR REPLACE VIEW vw_segment_hour_rolling AS

WITH segment_hour AS (
    SELECT
        risk_segment,
        hour_index,
        COUNT(*) AS txn_count,
        SUM(is_fraud) AS fraud_count,
        SUM(CASE WHEN is_fraud = 1 THEN amount ELSE 0 END) AS fraud_amount
    FROM fraud_txn
    GROUP BY risk_segment, hour_index
)
SELECT
    risk_segment,
    hour_index,
    hour_index % 24 AS hour_of_day,
    txn_count,
    fraud_count,
    ROUND(fraud_count::numeric / txn_count, 6) AS hourly_fraud_rate,
    SUM(txn_count) OVER w3 AS txn_3h,
    SUM(fraud_count) OVER w3 AS fraud_3h,
    ROUND(
        (SUM(fraud_count) OVER w3)::numeric /
        NULLIF(SUM(txn_count) OVER w3, 0), 6
    ) AS rolling_3h_fraud_rate,
    ROUND(
        AVG(fraud_count::numeric / txn_count) OVER w3, 6
    ) AS rolling_3h_avg_of_rates,
    SUM(fraud_amount) OVER w3 AS fraud_loss_3h
FROM segment_hour
WINDOW w3 AS (
    PARTITION BY risk_segment
    ORDER BY hour_index
    RANGE BETWEEN 2 PRECEDING AND CURRENT ROW
);


-- Reporting View 2: Transaction volume spike detection

CREATE OR REPLACE VIEW vw_volume_spikes AS

WITH params AS (
    SELECT
        4.0::numeric AS spike_multiplier,
        24 AS baseline_hours,
        12 AS min_history_hours,
        20 AS min_volume
),
segment_hour AS (
    SELECT
        risk_segment,
        hour_index,
        COUNT(*) AS txn_count,
        SUM(is_fraud) AS fraud_count,
        COALESCE(SUM(amount), 0) AS txn_amount
    FROM fraud_txn
    GROUP BY risk_segment, hour_index
),
dense_grid AS (
    SELECT
        s.risk_segment,
        h.hour_index,
        COALESCE(sh.txn_count, 0) AS txn_count,
        COALESCE(sh.fraud_count, 0) AS fraud_count,
        COALESCE(sh.txn_amount, 0) AS txn_amount
    FROM (
        SELECT DISTINCT risk_segment
        FROM fraud_txn
    ) s
    CROSS JOIN generate_series(0, 47) AS h(hour_index)
    LEFT JOIN segment_hour sh
        ON sh.risk_segment = s.risk_segment
       AND sh.hour_index = h.hour_index
),
baseline AS (
    SELECT
        *,
        AVG(txn_count::numeric) OVER (
            PARTITION BY risk_segment
            ORDER BY hour_index
            ROWS BETWEEN 24 PRECEDING AND 1 PRECEDING
        ) AS avg_trailing_24h,
        COUNT(*) OVER (
            PARTITION BY risk_segment
            ORDER BY hour_index
            ROWS BETWEEN 24 PRECEDING AND 1 PRECEDING
        ) AS history_hours,
        LAG(txn_count, 24) OVER (
            PARTITION BY risk_segment
            ORDER BY hour_index
        ) AS same_hour_prev_day
    FROM dense_grid
),
scored AS (
    SELECT
        b.*,
        p.spike_multiplier,
        p.min_history_hours,
        p.min_volume,
        b.txn_count::numeric /
            NULLIF(b.avg_trailing_24h, 0) AS spike_ratio,
        (b.txn_count - b.avg_trailing_24h)::numeric /
            NULLIF(b.avg_trailing_24h, 0) * 100 AS pct_change
    FROM baseline b
    CROSS JOIN params p
)
SELECT
    s.risk_segment,
    sp.risk_tier,
    s.hour_index,
    s.hour_index % 24 AS hour_of_day,
    s.txn_count,
    s.fraud_count,
    s.txn_amount,
    ROUND(s.avg_trailing_24h, 2) AS avg_trailing_24h,
    s.history_hours,
    s.same_hour_prev_day,
    ROUND(s.spike_ratio, 2) AS spike_ratio,
    ROUND(s.pct_change, 2) AS pct_change,
    CASE
        WHEN s.same_hour_prev_day IS NOT NULL
         AND s.txn_count >= s.spike_multiplier * s.same_hour_prev_day
        THEN 'Spike vs baseline AND vs same hour yesterday'
        ELSE 'Spike vs baseline only'
    END AS spike_type
FROM scored s
JOIN segment_profile sp
    ON sp.risk_segment = s.risk_segment
WHERE s.history_hours >= s.min_history_hours
  AND s.txn_count >= s.min_volume
  AND s.spike_ratio >= s.spike_multiplier;

  -- Reporting View 3: Statistically significant peak fraud hours

CREATE OR REPLACE VIEW vw_peak_fraud_hours AS

WITH overall AS (
    SELECT
        SUM(is_fraud)::numeric / COUNT(*) AS p0
    FROM fraud_txn
),
by_hour AS (
    SELECT
        hour_of_day,
        COUNT(*) AS n,
        SUM(is_fraud) AS frauds,
        SUM(is_fraud)::numeric / COUNT(*) AS p_hat,
        SUM(amount) FILTER (WHERE is_fraud = 1) AS fraud_loss,
        AVG(fraud_probability) AS avg_model_probability
    FROM fraud_txn
    GROUP BY hour_of_day
),
tested AS (
    SELECT
        h.*,
        o.p0,
        (h.p_hat - o.p0) /
        SQRT(o.p0 * (1 - o.p0) / h.n) AS z_score
    FROM by_hour h
    CROSS JOIN overall o
)
SELECT
    hour_of_day,
    n AS transactions,
    frauds,
    ROUND(p_hat * 100, 4) AS fraud_rate_pct,
    ROUND(p_hat / p0, 2) AS lift_vs_overall,
    ROUND(z_score, 2) AS z_score,
    CASE
        WHEN z_score > 3.08 THEN 'Elevated (Bonferroni)'
        WHEN z_score > 1.96 THEN 'Elevated (95%)'
        WHEN z_score < -1.96 THEN 'Below normal'
        ELSE 'Within normal range'
    END AS significance,
    ROUND(COALESCE(fraud_loss, 0), 2) AS fraud_loss,
    ROUND(avg_model_probability, 6) AS avg_model_probability,
    RANK() OVER (ORDER BY p_hat DESC) AS rate_rank,
    RANK() OVER (
        ORDER BY fraud_loss DESC NULLS LAST
    ) AS loss_rank
FROM tested;

-- Reporting View 4: Transaction-level BI reporting view

CREATE OR REPLACE VIEW vw_fraud_txn_bi AS
SELECT
    t.*,
    s.risk_tier,
    s.fraud_rate AS segment_fraud_rate
FROM fraud_txn t
JOIN segment_profile s USING (risk_segment);