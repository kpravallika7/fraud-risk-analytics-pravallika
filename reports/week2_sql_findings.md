# Week 2 – SQL Findings Report

## 1. Project Overview

This report documents the SQL-based fraud risk analysis performed using PostgreSQL for the Visa Predictive Fraud Analytics & Behavioural Risk Segmentation project.

The analysis covers three key areas:

1. Rolling 3-hour fraud rate by Behavioural Risk Segment.
2. Transaction volume spike detection against a trailing baseline.
3. Statistically significant fraud peak-hour identification using proportion Z-scores and Bonferroni correction.

The SQL analyses use the cleaned and scored transaction data generated during Week 1.

## 2. Data Reconciliation

The transaction data loaded into PostgreSQL was reconciled against the Week 1 processed dataset.

| Metric                        | Verified value |
| ----------------------------- | -------------: |
| Total transactions            |        283,726 |
| Fraudulent transactions       |            473 |
| Total fraud loss              |      58,591.39 |
| Behavioural Risk Segments     |             20 |
| Missing values in raw dataset |              0 |
| Duplicate rows removed        |          1,081 |

The transaction count, fraud count and total fraud loss match the Week 1 outputs. This confirms that the SQL database was populated consistently with the processed Python data.

## 3. Query 1 – Rolling 3-Hour Fraud Rate by Behavioural Risk Segment

### 3.1 Objective

The objective is to identify Behavioural Risk Segments experiencing elevated fraud activity over a rolling three-hour window. Aggregating transactions by segment and hour before applying a window function helps smooth individual hourly fluctuations.

### 3.2 Methodology

- Transactions were grouped by `risk_segment` and `hour_index`.
- A window function was partitioned by risk segment and ordered by hour index.
- `RANGE BETWEEN 2 PRECEDING AND CURRENT ROW` was used to calculate the rolling three-hour window.
- The weighted rolling fraud rate was calculated as total fraud transactions divided by total transactions within the window.
- The simple average of hourly fraud rates was also calculated for comparison.
- Fraud loss was aggregated over the same rolling window.

The weighted rolling fraud rate was used as the primary reporting metric, as it accounts for differences in transaction volume between hours.

### 3.3 Top Three Peak-Risk Segments

The follow-up query selected the highest rolling fraud rate for each segment, considering only windows containing at least 100 transactions.

| Risk Segment | Peak Hour Index | Transactions (3h) | Frauds (3h) | Rolling Fraud Rate | Fraud Loss (3h) |
| ------------ | --------------: | ----------------: | ----------: | -----------------: | --------------: |
| BRS-11       |               7 |               128 |          33 |           25.7813% |        3,517.46 |
| BRS-03       |              26 |               223 |          11 |            4.9327% |        1,328.62 |
| BRS-13       |               8 |               152 |           4 |            2.6316% |            5.80 |

### 3.4 Weighted Rate Validation

The BRS-11 rolling fraud rate was independently validated using Python.

The three-hour window covering hour indexes 5, 6 and 7 contained:

| Hour Index | Transactions | Frauds | Hourly Fraud Rate |
| ---------: | -----------: | -----: | ----------------: |
|          5 |           35 |     11 |          31.4286% |
|          6 |           52 |      2 |           3.8462% |
|          7 |           41 |     20 |          48.7805% |
|  **Total** |      **128** | **33** |      **25.7813%** |

Weighted rolling fraud rate:

`33 / 128 × 100 = 25.7813%`

The simple average of the three hourly fraud rates was 28.0184%.

The two values differ because the simple average gives equal importance to each hour, regardless of transaction volume. The weighted rate accounts for all transactions and is therefore more appropriate for reporting the overall three-hour fraud rate.

### 3.5 RANGE Versus ROWS Window Frames

`RANGE BETWEEN 2 PRECEDING AND CURRENT ROW` uses the numeric difference in the ordering column. With `hour_index`, it includes the current hour and the two preceding hour indexes.

A `ROWS` frame instead counts preceding rows. If a segment has an hour with no transactions, that hour may be absent from the grouped data. A `ROWS` frame could therefore extend across a gap and include an older hour rather than the intended consecutive three-hour period.

For this analysis, `RANGE` is appropriate because the requirement is based on hour-index distance rather than simply the number of available rows.

### 3.6 Key Findings

- BRS-11 recorded the highest peak rolling fraud rate at 25.7813%, making it the most prominent short-window fraud concentration.
- BRS-03 recorded the second-highest peak rolling fraud rate at 4.9327%.
- BRS-13 recorded the third-highest peak rolling fraud rate at 2.6316%.
- The minimum transaction requirement of 100 helps reduce misleading results from very small samples.

## 4. Query 2 – Transaction Volume Spike Detection

### 4.1 Objective

The objective is to identify Behavioural Risk Segments experiencing unusually high transaction volumes compared with their recent historical activity.

A volume spike is defined as transaction volume reaching at least four times the trailing baseline, representing a 300% or greater increase over the baseline.

### 4.2 Methodology

The analysis used the following approach:

1. Created a dense hourly grid containing every Behavioural Risk Segment and all 48 hour indexes.
2. Left-joined transaction data to the grid so that hours with zero transactions were included in the baseline.
3. Calculated the trailing 24-hour average transaction volume, excluding the current hour.
4. Required at least 12 hours of historical observations.
5. Ignored spikes with fewer than 20 transactions.
6. Flagged hours where the current transaction volume was at least four times the trailing baseline.
7. Compared the current volume with the same hour in the previous day using `LAG(txn_count, 24)`.

Two spike classifications were used:

- **Spike vs baseline AND vs same hour yesterday:** The current volume exceeded both the trailing baseline and the previous day's same-hour volume by at least four times.
- **Spike vs baseline only:** The current volume exceeded the trailing baseline by at least four times but did not meet the four-times comparison against the previous day's same hour.

### 4.3 Detection Summary

| Metric                                                      |          Result |
| ----------------------------------------------------------- | --------------: |
| Total flagged volume spikes                                 |              24 |
| Spikes exceeding baseline and same-hour previous-day volume |              18 |
| Spikes exceeding baseline only                              |               6 |
| Spike multiplier                                            |              4× |
| Trailing baseline                                           |        24 hours |
| Minimum history                                             |        12 hours |
| Minimum current volume                                      | 20 transactions |

### 4.4 All Detected Volume Spikes

The following table contains all 24 flagged spikes, ordered by spike ratio.

| Risk Segment | Risk Tier | Hour Index | Hour of Day | Transactions | Frauds | Transaction Amount | Trailing 24h Baseline | Same Hour Previous Day | Spike Ratio | Change vs Trailing Baseline | Spike Type                      |
| ------------ | --------- | ---------: | ----------: | -----------: | -----: | -----------------: | --------------------: | ---------------------: | ----------: | --------------------------: | ------------------------------- |
| BRS-01       | Low       |         24 |           0 |         1121 |      0 |           35657.90 |                 71.67 |                     87 |      15.64x |                    1464.19% | Baseline and previous-day spike |
| BRS-06       | Medium    |         25 |           1 |          720 |      0 |           43444.51 |                 79.96 |                    355 |       9.00x |                     800.47% | Baseline only                   |
| BRS-01       | Low       |         33 |           9 |         1473 |      1 |           73477.69 |                188.25 |                     95 |       7.82x |                     682.47% | Baseline and previous-day spike |
| BRS-06       | Medium    |         27 |           3 |          787 |      0 |           30854.10 |                110.13 |                    375 |       7.15x |                     614.64% | Baseline only                   |
| BRS-01       | Low       |         32 |           8 |         1045 |      1 |           37102.28 |                146.79 |                     50 |       7.12x |                     611.89% | Baseline and previous-day spike |
| BRS-01       | Low       |         31 |           7 |          810 |      0 |           21030.46 |                114.83 |                     43 |       7.05x |                     605.37% | Baseline and previous-day spike |
| BRS-13       | High      |         31 |           7 |          660 |      0 |           16181.65 |                 96.96 |                     59 |       6.81x |                     580.70% | Baseline and previous-day spike |
| BRS-01       | Low       |         34 |          10 |         1588 |      2 |           84134.04 |                245.67 |                    108 |       6.46x |                     546.40% | Baseline and previous-day spike |
| BRS-13       | High      |         33 |           9 |          927 |      0 |           44340.90 |                143.83 |                     98 |       6.44x |                     544.50% | Baseline and previous-day spike |
| BRS-06       | Medium    |         26 |           2 |          599 |      0 |           32856.68 |                 95.17 |                    240 |       6.29x |                     529.42% | Baseline only                   |
| BRS-02       | Low       |         33 |           9 |          919 |      0 |          129300.08 |                147.29 |                    145 |       6.24x |                     523.93% | Baseline and previous-day spike |
| BRS-06       | Medium    |         30 |           6 |          877 |      1 |           46569.32 |                143.67 |                    396 |       6.10x |                     510.44% | Baseline only                   |
| BRS-02       | Low       |         34 |          10 |         1028 |      0 |          154484.86 |                179.54 |                    150 |       5.73x |                     472.57% | Baseline and previous-day spike |
| BRS-18       | Low       |         30 |           6 |          997 |      0 |           32445.51 |                184.79 |                   1137 |       5.40x |                     439.53% | Baseline only                   |
| BRS-13       | High      |         34 |          10 |          949 |      1 |           39788.02 |                178.38 |                    111 |       5.32x |                     432.03% | Baseline and previous-day spike |
| BRS-13       | High      |         24 |           0 |          426 |      0 |           14457.52 |                 81.04 |                     46 |       5.26x |                     425.66% | Baseline and previous-day spike |
| BRS-02       | Low       |         31 |           7 |          549 |      0 |           32006.50 |                105.54 |                     30 |       5.20x |                     420.17% | Baseline and previous-day spike |
| BRS-01       | Low       |         35 |          11 |         1566 |      2 |           79020.15 |                307.33 |                    105 |       5.10x |                     409.54% | Baseline and previous-day spike |
| BRS-13       | High      |         32 |           8 |          617 |      1 |           21129.24 |                122.00 |                     93 |       5.06x |                     405.74% | Baseline and previous-day spike |
| BRS-02       | Low       |         35 |          11 |          980 |      0 |          166210.83 |                216.13 |                    154 |       4.53x |                     353.44% | Baseline and previous-day spike |
| BRS-13       | High      |         35 |          11 |          964 |      4 |           45910.26 |                213.29 |                    119 |       4.52x |                     351.96% | Baseline and previous-day spike |
| BRS-01       | Low       |         36 |          12 |         1611 |      1 |           79253.68 |                368.21 |                     95 |       4.38x |                     337.52% | Baseline and previous-day spike |
| BRS-02       | Low       |         32 |           8 |          542 |      0 |           76738.67 |                127.17 |                     59 |       4.26x |                     326.21% | Baseline and previous-day spike |
| BRS-06       | Medium    |         28 |           4 |          516 |      2 |           29899.65 |                127.29 |                    184 |       4.05x |                     305.37% | Baseline only                   |

### Key Findings

- A total of 24 volume spikes were identified across the behavioural risk segments.
- BRS-01 at hour index 24 recorded the largest spike, with 1,121 transactions, approximately 15.64 times its trailing 24-hour average.
- BRS-06 at hour index 25 recorded a 9.00x increase over its baseline.
- BRS-18 at hour index 30 recorded a 5.40x baseline increase, even though its transaction volume was lower than the same hour on the previous day. This demonstrates why trailing-baseline and previous-day comparisons provide different insights.
- BRS-13 at hour index 35 recorded the highest fraud count among the detected spikes, with 4 fraudulent transactions.
- Several large volume spikes contained no fraudulent transactions. Therefore, unusual transaction volume should be treated as an operational monitoring signal rather than direct evidence of fraud.

The percentage change is calculated against the trailing 24-hour average:

Percentage Change = ((Current Transactions - Trailing Average) / Trailing Average) × 100

The spike classification separately compares current transaction volume with the same hour on the previous day.

### 4.5 Interpretation of Detected Spikes

**BRS-01 – Largest volume anomaly**

BRS-01 recorded the largest spike at hour index 24, with 1,121 transactions against a trailing baseline of 71.67, representing a 15.64× increase. However, no fraudulent transactions were recorded in this hour.

BRS-01 also experienced several spikes between hour indexes 31 and 36. These repeated volume increases deserve monitoring, even though the associated fraud counts were relatively low.

**BRS-13 – High-risk segment activity**

BRS-13 recorded several significant volume increases. Its largest fraud count among the flagged spikes occurred at hour index 35, with 4 fraudulent transactions out of 964 total transactions.

This segment deserves attention because it is classified as High risk and showed repeated volume anomalies.

**BRS-06 – Repeated baseline-only spikes**

BRS-06 recorded five baseline-only spikes. These indicate unusually high activity relative to the trailing average, but they did not meet the four-times comparison against the previous day's same-hour volume.

**BRS-18 – Baseline spike without previous-day increase**

At hour index 30, BRS-18 recorded 997 transactions against a trailing baseline of 184.79, producing a 5.40× spike. However, the previous day's same-hour volume was 1,137 transactions.

This represents a 12.31% decrease compared with the previous day's same-hour volume, despite the 5.40× increase over the trailing baseline.The event is therefore classified as a baseline-only spike and may reflect normal variation in daily transaction patterns rather than a new volume surge.

### 4.6 Key Findings and Business Interpretation

- BRS-01 produced the largest volume anomaly, but its largest spike had no associated fraud.
- BRS-13 showed repeated volume anomalies and recorded the highest fraud count among the flagged spike hours, with four frauds at hour index 35.
- A high transaction-volume spike does not necessarily indicate fraudulent activity.
- Comparing volume against both the trailing baseline and the same hour on the previous day helps distinguish unusual activity from recurring daily patterns.
- Volume anomalies should be treated as operational monitoring alerts and evaluated alongside fraud probability, fraud count and financial loss.

## 5. Query 3 – Statistically Significant Fraud Peak Hours

### 5.1 Objective

The objective is to identify hours where the fraud rate is statistically higher or lower than the overall dataset fraud rate.

Simply ranking hours by fraud rate can be misleading because hours with fewer transactions may show unusually high rates due to small sample sizes.

A one-sample proportion Z-test was therefore used to evaluate each hour against the overall fraud rate.

### 5.2 Statistical Methodology

The overall fraud proportion was calculated as:

`p0 = Total Fraud Transactions / Total Transactions`

For each hour, the Z-score was calculated using:

`Z = (p_hour - p0) / SQRT(p0 × (1 - p0) / n_hour)`

Where:

- `p_hour` = fraud proportion for the individual hour.
- `p0` = overall dataset fraud proportion.
- `n_hour` = total transactions during that hour.

Two significance thresholds were used:

| Test                     | Z-score threshold | Purpose                                                       |
| ------------------------ | ----------------: | ------------------------------------------------------------- |
| Standard 95% test        |          Z > 1.96 | Identifies statistically elevated fraud rates                 |
| Bonferroni-adjusted test |          Z > 3.08 | Applies a stricter threshold for 24 simultaneous hourly tests |

The Bonferroni threshold reduces the likelihood of false-positive findings caused by conducting multiple statistical tests.

### 5.3 Statistical Results Summary

| Significance Category | Number of Hours | Hour Indexes    |
| --------------------- | --------------: | --------------- |
| Elevated (Bonferroni) |               5 | 2, 3, 4, 7, 11  |
| Elevated (95%)        |               1 | 5               |
| Below normal          |               4 | 9, 10, 21, 22   |
| Within normal range   |              14 | Remaining hours |

### 5.4 Highest Fraud-Rate Hours

| Hour Index | Transactions | Fraud Count | Fraud Rate | Z-score | Significance          |
| ---------: | -----------: | ----------: | ---------: | ------: | --------------------- |
|          2 |        3,308 |          48 |    1.4510% |   18.11 | Elevated (Bonferroni) |
|          4 |        2,204 |          23 |    1.0436% |   10.09 | Elevated (Bonferroni) |
|          3 |        3,487 |          17 |    0.4875% |    4.64 | Elevated (Bonferroni) |
|          5 |        2,988 |          11 |    0.3681% |    2.70 | Elevated (95%)        |
|          7 |        7,233 |          23 |    0.3180% |    3.15 | Elevated (Bonferroni) |
|         11 |       16,781 |          53 |    0.3158% |    4.74 | Elevated (Bonferroni) |

Hour index 2 recorded the highest fraud rate at 1.4510%, approximately 8.70 times the overall fraud rate.

Hour index 11 recorded the highest fraud count, with 53 fraudulent transactions.

### 5.5 Fraud Rate Ranking Versus Financial Loss Ranking

Fraud rate and fraud loss measure different aspects of risk. A high fraud rate does not necessarily produce the highest financial loss.

| Hour Index | Fraud Rate | Rate Rank | Fraud Loss | Loss Rank |
| ---------: | ---------: | --------: | ---------: | --------: |
|          2 |    1.4510% |         1 |   3,753.16 |         4 |
|          3 |    0.4875% |         3 |     233.91 |        24 |
|          4 |    1.0436% |         2 |   1,548.20 |        15 |
|          7 |    0.3180% |         5 |   2,757.78 |         8 |
|         11 |    0.3158% |         6 |   6,570.73 |         1 |
|         18 |    0.1651% |        10 |   6,340.14 |         2 |

Key observations:

- Hour index 2 had the highest fraud rate but ranked fourth in financial loss.
- Hour index 11 generated the highest fraud loss of 6,570.73 and had the highest fraud count.
- Hour index 18 generated the second-highest fraud loss despite ranking tenth in fraud rate.
- Hour index 3 ranked third in fraud rate but last in financial loss.

### 5.6 Business Interpretation

Fraud monitoring should consider both the frequency of fraudulent transactions and their financial impact.

- Hours 2, 3 and 4 deserve attention because of their statistically elevated fraud rates.
- Hour 11 deserves financial-risk attention because it recorded the highest fraud count and fraud loss.
- Hour 18 should also be monitored because of its substantial financial loss despite a comparatively moderate fraud rate.
- The difference between rate ranking and loss ranking demonstrates why fraud operations should not rely on a single metric.

All hour indexes represent elapsed-time buckets relative to the beginning of the dataset capture. They do not represent actual clock hours.

## 6. Reporting Views and Production Readiness

### 6.1 Reporting Views Created

Four PostgreSQL reporting views were created successfully:

| View                      | Purpose                                     | Verified Rows |
| ------------------------- | ------------------------------------------- | ------------: |
| `vw_segment_hour_rolling` | Segment-level rolling 3-hour fraud analysis |           817 |
| `vw_volume_spikes`        | Behavioural segment volume spike detection  |            24 |
| `vw_peak_fraud_hours`     | Hourly fraud-rate statistical analysis      |            24 |
| `vw_fraud_txn_bi`         | Transaction-level data for BI reporting     |       283,726 |

The transaction-level reporting view was reconciled against the source table and contains the same 283,726 transactions.

### 6.2 Production 30-Day Volume Spike Query

A separate production-oriented SQL script, `02b_volume_spike_30day_production.sql`, was prepared using a 30-day rolling baseline at merchant level.

This query could not be validated against the current dataset because the Kaggle dataset covers only 48 hours of elapsed time and does not contain `merchant_id` or a real transaction timestamp.

For production use, a complete merchant-date calendar should be generated and left-joined with daily transaction counts. Missing merchant-date combinations should be assigned zero transactions before calculating the rolling baseline. This ensures that days with no transactions are included in the baseline.

### 6.3 Week 2 Conclusion

The PostgreSQL analysis successfully implemented rolling fraud-rate monitoring, behavioural volume-spike detection, statistically significant peak fraud-hour identification, and reusable reporting views.

The results demonstrate that transaction-volume spikes do not necessarily indicate fraud. Fraud-rate concentration and monetary loss also provide different risk perspectives and should be monitored together.

The production 30-day query remains a prepared extension because the current dataset does not contain the required merchant and timestamp fields.
