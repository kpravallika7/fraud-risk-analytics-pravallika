
-- 02b_volume_spike_30day_production.sql
-- Production version: requires txn_ts (TIMESTAMP) and merchant_id columns.
-- Cannot be fully tested using the current 48-hour source dataset.

WITH daily AS (
    SELECT
        merchant_id,
        DATE_TRUNC('day', txn_ts)::date AS txn_date,
        COUNT(*) AS txn_count
    FROM payments.transactions
    WHERE txn_ts >= CURRENT_DATE - INTERVAL '45 days'
    GROUP BY
        merchant_id,
        DATE_TRUNC('day', txn_ts)::date
),

baseline AS (
    SELECT
        d.*,
        AVG(txn_count) OVER (
            PARTITION BY merchant_id
            ORDER BY txn_date
            RANGE BETWEEN INTERVAL '30 days' PRECEDING
                      AND INTERVAL '1 day' PRECEDING
        ) AS avg_30d,
        COUNT(*) OVER (
            PARTITION BY merchant_id
            ORDER BY txn_date
            RANGE BETWEEN INTERVAL '30 days' PRECEDING
                      AND INTERVAL '1 day' PRECEDING
        ) AS active_days_30d
    FROM daily d
)

SELECT
    merchant_id,
    txn_date,
    txn_count,
    ROUND(avg_30d, 1) AS avg_30d,
    ROUND(
        (txn_count - avg_30d) / avg_30d * 100,
        1
    ) AS pct_over_baseline
FROM baseline
WHERE active_days_30d >= 14
  AND txn_count >= 4 * avg_30d
  AND txn_date = CURRENT_DATE - 1
ORDER BY pct_over_baseline DESC;
