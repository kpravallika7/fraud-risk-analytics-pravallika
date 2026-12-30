# Visa Inc. – Credit Card Fraud Detection Using Machine Learning

## 1. Project Summary

This project develops a machine learning-based credit card fraud detection and behavioural risk analytics solution.
It analyses transaction data to identify suspicious activities and understand fraud patterns.
Python is used for data preparation, feature engineering, behavioural segmentation and predictive modelling.
PostgreSQL and Excel support fraud analytics and statistical analysis, while Power BI provides interactive risk monitoring.
The project evaluates fraud detection thresholds and presents a business recommendation based on fraud loss and alert trade-offs.

## 2. Technology Stack

| Category              | Technologies                                            |
| --------------------- | ------------------------------------------------------- |
| Programming           | Python                                                  |
| Data Processing       | Pandas, NumPy                                           |
| Machine Learning      | Scikit-learn, Logistic Regression, HistGradientBoosting |
| Imbalanced Data       | SMOTE, Imbalanced-learn                                 |
| Database              | PostgreSQL                                              |
| Statistical Analysis  | Microsoft Excel                                         |
| Business Intelligence | Power BI                                                |
| Visualisation         | Matplotlib                                              |
| Development Tools     | Jupyter Notebook, VS Code                               |
| Version Control       | Git, GitHub                                             |

## 3. Project Structure

```text
fraud-risk-analytics-pravallika/
│
├── README.md
├── requirements.txt
├── .gitignore
│
├── data/
│   └── processed/
│       ├── data_quality_audit.json
│       ├── segment_profile.csv
│       ├── test.parquet
│       ├── threshold_curve.csv
│       ├── train_resampled.parquet
│       ├── transactions_clean.parquet
│       └── transactions_scored.csv
│
├── models/
│   ├── fraud_model.joblib
│   ├── robust_scaler.joblib
│   └── segment_kmeans.joblib
│
├── notebooks/
│   ├── 01_data_preparation.ipynb
│   └── 02_risk_scoring.ipynb
│
├── sql/
│   ├── 00_schema_and_load.sql
│   ├── 01_rolling_fraud_rate.sql
│   ├── 02_volume_spike_detection.sql
│   ├── 02b_volume_spike_30day_production.sql
│   ├── 03_peak_fraud_hours.sql
│   └── 04_reporting_views.sql
│
├── excel/
│   └── Fraud_Statistical_Analysis.xlsx
│
├── dashboard/
│   ├── Visa_Risk_Command_Dashboard.pbix
│   └── Visa_Risk_Command_Dashboard.pdf
│
└── reports/
    ├── final_report.pdf
    ├── week1_data_quality_report.md
    ├── week2_sql_findings.md
    ├── week3_statistical_findings.md
    ├── sql_results/
    └── screenshots/
```

## 4. How to Run the Project

### Prerequisites

- Python 3.11 or compatible environment
- PostgreSQL
- Microsoft Excel
- Power BI Desktop
- Jupyter Notebook

### Initial Setup

Clone the repository:

```bash
git clone https://github.com/kpravallika7/fraud-risk-analytics-pravallika.git
cd fraud-risk-analytics-pravallika
```

Create and activate a virtual environment:

```bash
python -m venv .venv
```

Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Install the required Python packages:

```bash
pip install -r requirements.txt
```

**Dataset:** The original `creditcard.csv` is not included in the repository. Place the downloaded dataset inside `data/raw/` before running the data preparation notebook.

### Week 1 – Data Preparation and Machine Learning

1. Open `notebooks/01_data_preparation.ipynb`.
2. Run the notebook to audit the data, remove duplicates, engineer features, create behavioural risk segments and prepare training and testing datasets.
3. Open `notebooks/02_risk_scoring.ipynb`.
4. Run the model training, cross-validation, out-of-fold probability generation and threshold analysis.
5. Review the generated processed datasets and saved model artifacts in `data/processed/` and `models/`.

### Week 2 – PostgreSQL Fraud Analytics

1. Create a PostgreSQL database named `visa_fraud_risk_analytics`.
2. Configure the database connection and load the processed transaction data.
3. Execute the SQL scripts in the `sql/` folder in the appropriate order.
4. Review rolling fraud-rate analysis, volume spike detection, peak fraud-hour analysis and reporting views.
5. Review the exported query results in `reports/sql_results/` and the findings in `reports/week2_sql_findings.md`.

### Week 3 – Statistical Analysis and Excel

1. Open `excel/Fraud_Statistical_Analysis.xlsx`.
2. Review the transaction amount statistical analysis and Z-test.
3. Review the Top 50 Suspicious Transactions engine.
4. Test the threshold and risk-segment inputs.
5. Refer to `reports/week3_statistical_findings.md` for the documented findings.

### Week 4 – Power BI Dashboard and Reporting

1. Open `dashboard/Visa_Risk_Command_Dashboard.pbix` in Power BI Desktop.
2. Explore the Executive Overview, Behavioural Risk Segmentation and Transaction Drill-through pages.
3. Test the fraud probability threshold and review cost parameters.
4. Compare dashboard results with `data/processed/threshold_curve.csv`.
5. Refer to `dashboard/Visa_Risk_Command_Dashboard.pdf` and `reports/final_report.pdf` for the exported reports.

## 5. Golden Numbers and Model Performance

### Data Preparation

| Metric                                      |  Result |
| ------------------------------------------- | ------: |
| Original transactions                       | 284,807 |
| Original columns                            |      31 |
| Duplicate records removed                   |   1,081 |
| Cleaned transactions                        | 283,726 |
| Fraudulent transactions after deduplication |     473 |
| Behavioural risk segments                   |      20 |

### Model Comparison

| Model                | PR-AUC | ROC-AUC |
| -------------------- | -----: | ------: |
| Logistic Regression  | 0.7382 |  0.9780 |
| HistGradientBoosting | 0.8475 |  0.9836 |

**Selected model:** HistGradientBoosting.

### Threshold Analysis

| Metric               | Threshold 0.30 | Threshold 0.50 |
| -------------------- | -------------: | -------------: |
| Flagged transactions |            445 |            429 |
| True positives       |            395 |            390 |
| False positives      |             50 |             39 |
| Precision            |         88.76% |         90.91% |
| Recall               |         83.51% |         82.45% |
| Fraud loss captured  |      43,991.29 |      42,979.49 |

## 6. Key Findings

1. **Data quality:** The original dataset contained 1,081 duplicate records. After removing duplicates, 283,726 transactions remained, including 473 fraudulent transactions.
2. **Model performance:** HistGradientBoosting achieved a PR-AUC of 0.8475, outperforming Logistic Regression at 0.7382.
3. **Behavioural segmentation:** Twenty behavioural risk segments were created. BRS-11 showed a fraud rate of approximately 3.045%.
4. **Peak fraud activity:** Relative hour index 2 recorded 48 fraudulent transactions among 3,308 transactions, with a fraud rate of approximately 1.451%.
5. **Statistical analysis:** The two-sample Z-test produced a Z-statistic of approximately 2.961, exceeding the two-tailed critical value of 1.96 at the 5% significance level.

## 7. Recommended Fraud Probability Threshold

A threshold of **0.30** is recommended for consideration when the business prioritises identifying more fraudulent transactions and has sufficient capacity to review additional alerts.

Compared with a threshold of 0.50, the 0.30 threshold:

- Identifies five additional fraudulent transactions.
- Generates eleven additional false-positive alerts.
- Increases captured fraud loss by 1,011.80 in the analysed dataset.

The final operating threshold should depend on the organisation's fraud prevention priorities, alert review capacity and operational costs.

## 8. Power BI Dashboard Screenshots

### Executive Overview – Threshold 0.50

![Executive Overview at threshold 0.50](reports/screenshots/dashboard_threshold_050.png)

### Executive Overview – Threshold 0.30

![Executive Overview at threshold 0.30](reports/screenshots/dashboard_threshold_030.png)

The complete dashboard is available in the `dashboard/` folder.

## 9. Recorded Project Walkthrough

[Watch the Visa Fraud Risk Analytics Project Walkthrough](https://drive.google.com/file/d/14Ubxm12fotvMxFmqUdQFhwzWiza_dOnN/view?usp=drive_link)

## 10. Limitations

- The dataset covers approximately 48 hours of transaction activity.
- Features V1–V28 are anonymised, limiting direct business interpretation.
- The model demonstrates an analytical fraud detection workflow and is not a fully validated production-ready real-time fraud detection system.

## 11. Conclusion

This project demonstrates an end-to-end credit card fraud detection and risk analytics workflow using machine learning, PostgreSQL, Excel and Power BI. It combines predictive modelling, behavioural segmentation, statistical validation and interactive dashboard reporting to support informed fraud monitoring and risk management decisions.
