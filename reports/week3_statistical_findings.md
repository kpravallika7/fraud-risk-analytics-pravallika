# Week 3 – Statistical Findings and Fraud Risk Threshold Analysis

## 1. Project Overview

This report summarizes the Week 3 statistical analysis and fraud risk threshold evaluation for the Visa Credit Card Fraud Detection project.

The analysis focuses on:

- Comparing legitimate and fraudulent transaction amounts.
- Evaluating fraud detection performance at different risk score thresholds.
- Measuring precision, recall, false positives, and fraud loss captured or missed.
- Supporting business decisions through statistical and risk-based analysis.

## 2. Fraud Risk Threshold Comparison

Four risk score thresholds were evaluated: 30, 50, 70, and 99.

| KPI                 | Threshold 30 | Threshold 50 | Threshold 70 | Threshold 99 |
| ------------------- | -----------: | -----------: | -----------: | -----------: |
| Precision           |       88.76% |       90.91% |       92.77% |       96.91% |
| Recall              |       83.51% |       82.45% |       81.40% |       72.94% |
| False Positives     |           50 |           39 |           30 |           11 |
| Fraud Loss Captured |    43,991.29 |    42,979.49 |    42,701.30 |    38,296.46 |
| Fraud Loss Missed   |    14,600.10 |    15,611.90 |    15,890.09 |    20,294.93 |

## 3. Threshold Analysis

### Threshold 30

- Precision: 88.76%
- Recall: 83.51%
- False positives: 50
- Fraud loss captured: 43,991.29

This threshold captures the highest fraud loss among the four tested thresholds, but generates the most false positives.

### Threshold 50

- Precision: 90.91%
- Recall: 82.45%
- False positives: 39
- Fraud loss captured: 42,979.49

This threshold offers a reasonable balance between fraud detection and the number of legitimate transactions flagged for review.

### Threshold 70

- Precision: 92.77%
- Recall: 81.40%
- False positives: 30
- Fraud loss captured: 42,701.30

This threshold improves precision and reduces false positives while retaining relatively high recall.

### Threshold 99

- Precision: 96.91%
- Recall: 72.94%
- False positives: 11
- Fraud loss captured: 38,296.46

This threshold is highly selective, producing the fewest false positives. However, it misses more fraudulent transactions and associated financial loss.

## 4. Business Interpretation

Increasing the risk score threshold improves precision and reduces false positives. However, recall and fraud loss captured decrease as the threshold becomes more restrictive.

A lower threshold helps capture more fraudulent activity but increases the number of legitimate transactions requiring manual review.

Threshold 50 is selected as a reasonable working default for the dashboard because it provides a practical balance between fraud detection coverage and review workload. This is a provisional operational choice, not a statistically optimized threshold.

## 5. Key Findings

1. Threshold 30 captures the highest fraud loss among the tested thresholds.
2. Threshold 99 achieves the highest precision and lowest false positive count.
3. Threshold 50 provides a balanced operating point for further evaluation.
4. Threshold selection should consider both financial fraud loss and the operational cost of manual reviews.
5. Fraud detection performance should not be evaluated using precision alone; recall and financial impact are also important.

## 6. Conclusion

The threshold analysis demonstrates the trade-off between fraud detection coverage and review efficiency. A threshold of 50 is retained as the default for further project analysis, while thresholds 30, 70, and 99 provide alternative operating scenarios.

The results support a risk-based fraud monitoring approach in which transactions with higher risk scores receive greater review priority.

## 7. Statistical Hypothesis Testing – Z-Test

### Objective

To determine whether the average transaction amount differs significantly between legitimate and fraudulent transactions.

### Methodology:

An independent two-sample Z-test with an unpooled standard error was conducted at a 5% significance level to compare the mean transaction amounts of legitimate and fraudulent transactions.

### Descriptive Statistics

| Statistic          | Legitimate Transactions | Fraudulent Transactions |
| ------------------ | ----------------------: | ----------------------: |
| Sample Size        |                 283,253 |                     473 |
| Mean Amount        |                 88.4136 |                123.8719 |
| Median Amount      |                 22.0000 |                  9.8200 |
| Standard Deviation |                250.3790 |                260.2110 |
| Variance           |             62,689.6551 |             67,709.7857 |
| Standard Error     |                  0.4704 |                 11.9645 |

### Hypothesis

- **Null Hypothesis (H0):** There is no significant difference between the mean transaction amounts of legitimate and fraudulent transactions.
- **Alternative Hypothesis (H1):** There is a significant difference between the mean transaction amounts of legitimate and fraudulent transactions.

### Z-Test Results

| Metric                               |                 Result |
| ------------------------------------ | ---------------------: |
| Significance Level                   |                   0.05 |
| Confidence Level                     |                    95% |
| Mean Difference (Fraud - Legitimate) |                35.4583 |
| Unpooled Standard Error              |                11.9738 |
| Z-Statistic                          |                 2.9613 |
| Two-Tailed P-Value                   |                 0.306% |
| Critical Z-Value                     |                ±1.9600 |
| Lower 95% Confidence Bound           |                11.9901 |
| Upper 95% Confidence Bound           |                58.9264 |
| Test Decision                        | Reject Null Hypothesis |

### Statistical Interpretation

The calculated p-value of 0.306% is lower than the significance level of 5%. Therefore, the null hypothesis is rejected.

The results provide statistically significant evidence of a difference in mean transaction amounts between legitimate and fraudulent transactions.

The 95% confidence interval ranges from 11.9901 to 58.9264, indicating that the estimated mean difference is positive.

### Mean vs. Median Analysis

The mean fraudulent transaction amount (123.8719) is higher than the mean legitimate transaction amount (88.4136).

However, the median fraudulent transaction amount (9.82) is lower than the median legitimate transaction amount (22.00).

This difference suggests right-skewness in both transaction groups, with relatively high-value transactions influencing their average amounts. Therefore, the mean alone does not represent the typical transaction amount.

### Business Implications

1. Fraudulent transactions have a statistically higher average transaction amount in this dataset.
2. The lower fraud median indicates that many fraudulent transactions are relatively small in value.
3. Fraud monitoring should consider transaction amount alongside risk scores, transaction patterns, and behavioral indicators.
4. Statistical significance does not automatically imply that transaction amount alone is an effective fraud predictor.

### Conclusion

The Z-test identifies a statistically significant difference in mean transaction amounts between legitimate and fraudulent transactions at the 5% significance level.

The mean-versus-median comparison also highlights the importance of considering skewness and outliers when interpreting financial transaction data.
