# Week 1 – Data Quality and Preparation Report

## 1. Project Overview

**Project:** Visa Inc. – Credit Card Fraud Detection Using Machine Learning  
**Week:** 1 – Data Understanding, Preparation and Risk Scoring  
**Dataset:** ULB Credit Card Fraud Detection Dataset

The objective of Week 1 was to inspect the transaction dataset, identify and address data-quality issues, engineer time and behavioural features, prepare leakage-safe training and testing datasets, and generate transaction-level fraud risk scores.

## 2. Raw Dataset Overview

The original dataset contained:

| Metric | Result |
|---|---:|
| Total transactions | 284,807 |
| Total columns | 31 |
| Legitimate transactions | 284,315 |
| Fraudulent transactions | 492 |
| Fraud rate | 0.1727% |
| Missing values | 0 |
| Duplicate rows | 1,081 |
| Zero-amount transactions | 1,825 |
| Maximum transaction amount | 25,691.16 |
| Time span | Approximately 48 hours |

The dataset contains anonymized PCA-transformed features (V1–V28), along with Time, Amount and Class. The Class column identifies fraudulent transactions.

## 3. Data Cleaning and Quality Checks

The initial audit identified 1,081 duplicate rows and no missing values.

Duplicate records were removed before further processing. A unique transaction identifier (`txn_id`) was created to support transaction-level tracking.

After cleaning:

| Metric | Result |
|---|---:|
| Transactions remaining | 283,726 |
| Fraudulent transactions | 473 |
| Legitimate transactions | 283,253 |
| Fraud rate | Approximately 0.1667% |

The fraud count decreased from 492 to 473 because some duplicate records belonged to the fraud class.

No missing-value imputation was required.

## 4. Feature Engineering

The original Time column represents elapsed seconds rather than actual calendar timestamps.

The following time-related features were engineered:

- `Hour_Index`
- `Hour_of_Day`
- `Day_Index`
- `Hour_Sin`
- `Hour_Cos`

The sine and cosine features represent cyclical time patterns.

A behavioural segmentation feature, `risk_segment`, was also created using MiniBatchKMeans clustering on the 28 anonymized PCA features (V1–V28).

The clustering process generated 20 behavioural risk segments.

## 5. Train-Test Split and Scaling

The cleaned dataset was divided using a stratified 80:20 train-test split.

| Dataset | Transactions | Fraud rate |
|---|---:|---:|
| Training | 226,980 | Approximately 0.167% |
| Testing | 56,746 | Approximately 0.167% |

Stratification maintained the original class distribution in both datasets.

RobustScaler was fitted using training data only. The fitted scaler was then applied to the relevant data, preventing information from the test set from influencing preprocessing.

Robust scaling was selected to reduce the influence of extreme values in transaction amount and time features.

## 6. Class Imbalance Handling

The cleaned dataset was highly imbalanced, with fraudulent transactions representing only a small fraction of all transactions.

SMOTE was applied only to the training data.

| Training data | Legitimate | Fraudulent |
|---|---:|---:|
| Before SMOTE | 226,602 | 378 |
| After SMOTE | 226,602 | 22,660 |

The resulting fraud proportion in the resampled training data was approximately 9.09%.

The test dataset was not resampled. This preserves the original class distribution for realistic model evaluation.

## 7. Data Leakage Prevention

The following controls were implemented:

- Stratified train-test splitting was performed before resampling.
- Scaling parameters were learned from training data only.
- SMOTE was restricted to training data.
- Model evaluation used stratified cross-validation.
- The test dataset retained its original class distribution.

These steps help prevent information leakage and provide a more reliable assessment of model performance.

## 8. Model Development Summary

Two classification models were evaluated using five-fold stratified cross-validation.

| Model | PR-AUC | ROC-AUC |
|---|---:|---:|
| Logistic Regression | 0.738242 | 0.977989 |
| HistGradientBoosting | 0.847464 | 0.983648 |

PR-AUC was treated as the primary evaluation metric because the dataset is highly imbalanced.

HistGradientBoosting achieved the stronger cross-validation results and was selected for transaction-level risk scoring.

## 9. Generated Outputs

The following Week 1 outputs were generated:

| File | Purpose |
|---|---|
| `data_quality_audit.json` | Data-quality audit results |
| `transactions_clean.parquet` | Cleaned transaction dataset |
| `train_resampled.parquet` | Resampled training dataset |
| `test.parquet` | Original-distribution test dataset |
| `robust_scaler.joblib` | Fitted robust scaler |
| `segment_kmeans.joblib` | Behavioural segmentation model |
| `fraud_model.joblib` | Selected fraud classification model |
| `transactions_scored.csv` | Transaction-level fraud scores |
| `segment_profile.csv` | Behavioural segment summaries |
| `threshold_curve.csv` | Fraud detection threshold analysis |

## 10. Data Reconciliation

The cleaned transaction dataset and generated risk-scoring outputs were reconciled.

| Validation | Expected result |
|---|---:|
| Cleaned transactions | 283,726 |
| Fraudulent transactions | 473 |
| Total fraud loss | 58,591.39 |
| Behavioural segments | 20 |

The transaction-level scoring output contained 283,726 records, matching the cleaned dataset.

## 11. Conclusion

Week 1 established a reproducible data preparation and machine learning foundation for the Visa fraud analytics project.

Duplicate records were removed, time-based and behavioural features were generated, and the data was split and preprocessed using leakage-prevention controls. SMOTE addressed class imbalance in the training data only.

HistGradientBoosting achieved the strongest cross-validation performance among the evaluated models and was selected to generate transaction-level fraud probabilities and risk scores.

The prepared datasets, models, segment profiles and threshold analysis outputs provide the foundation for the subsequent SQL, Excel and Power BI analysis.
