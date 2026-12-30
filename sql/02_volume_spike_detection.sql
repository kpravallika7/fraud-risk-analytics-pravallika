
-- 02_volume_spike_detection.sql
-- Detect transaction volume spikes by behavioural risk segment.
-- A spike is at least 4x the trailing 24-hour average.
-- Also compare the current hour with the same hour on the previous day.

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
  AND s.spike_ratio >= s.spike_multiplier
ORDER BY s.spike_ratio DESC, s.risk_segment, s.hour_index;
