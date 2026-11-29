# Predictive Fraud Analytics & Behavioural Risk Segmentation

## Summary
This project builds a fraud risk system for card transactions, the kind of work a payments risk
analytics team does. It scores every transaction with a fraud probability, groups transactions
into 20 behavioural risk segments, and measures what happens when the alert threshold moves.
Later weeks add SQL analysis, an Excel statistical test, and a Power BI/Tableau dashboard.
Week 1 (Python) is complete: data cleaning, feature engineering, segmentation and model scoring.

## Dataset
Kaggle "Credit Card Fraud Detection" (mlg-ulb/creditcardfraud): 284,807 card transactions over
about 48 hours, 492 of them fraud (0.17%). Features V1-V28 are anonymised PCA components, plus
`Time`, `Amount` and `Class`. The raw file is not committed to Git.

## How to run
1. Create a virtual environment and install the libraries:
   `python -m venv .venv`, activate it, then `python -m pip install -r requirements.txt`
2. Download `creditcard.csv` from Kaggle and save it as `data/raw/creditcard.csv`
3. Run `notebooks/01_data_preparation.ipynb`, then `notebooks/02_risk_scoring.ipynb`
   (Restart and Run All). This recreates `data/processed/` and `models/`, which are not
   committed because of their size.

## Project structure
- `notebooks/`: 01 data preparation, 02 risk scoring and threshold analysis
- `data/raw/`, `data/processed/`: input data and generated outputs (both git-ignored)
- `models/`: saved scaler, K-Means segmenter and final model (git-ignored)
- `reports/`: written reports and evidence screenshots
- `sql/`, `excel/`, `dashboard/`: added in Weeks 2-4

## Golden numbers (every later week must reproduce these)
| Metric | Value |
|---|---|
| Transactions (after removing 1,081 duplicates) | 283,726 |
| Fraud count | 473 |
| Total fraud loss | 58,591.39 |
| Best model | hist_gradient_boosting |
| PR-AUC / ROC-AUC (5-fold out-of-fold) | 0.8477 / 0.9852 |

## Week 1 results

**Data preparation**
- Removed 1,081 exact duplicate rows, which also removed 19 fraud cases (492 to 473).
- Built hour-of-day features from `Time`, including sine/cosine encoding.
- Created 20 Behavioural Risk Segments (BRS-01 to BRS-20) with K-Means on V1-V28, without using the fraud label.
- Split the data before scaling. RobustScaler and SMOTE (fraud raised to 10% of legitimate) were applied to training data only.

**Model comparison (5-fold stratified, out-of-fold)**
| Model | PR-AUC | ROC-AUC |
|---|---|---|
| hist_gradient_boosting | 0.8477 | 0.9852 |
| logistic_regression | 0.7384 | 0.9779 |

**Threshold trade-off**
| Threshold | Flagged | Precision | Recall | False positive rate |
|---|---|---|---|---|
| 0.3 | 445 | 0.8854 | 0.8330 | 0.000180 |
| 0.5 | 428 | 0.9136 | 0.8266 | 0.000131 |
| 0.7 | 415 | 0.9277 | 0.8140 | 0.000106 |

Full details are in `reports/week1_data_quality_report.md`.

## Key findings
- Fraud amounts are skewed: in the raw data the fraud mean (122.21) is higher than the legitimate mean (88.29), but the fraud median (9.25) is much lower than the legitimate median (22.00). The typical fraud is small and a few large ones pull the mean up.
- PR-AUC separates the models much more clearly than ROC-AUC (0.85 vs 0.74, against 0.985 vs 0.978), which is why PR-AUC is the main metric.
- Raising the threshold from 0.3 to 0.5 costs about 3 caught frauds and removes about 14 false alarms. Going from 0.5 to 0.7 loses about 6 more frauds (roughly 1,280 in prevented loss) for only about 7 fewer false alarms.
- Missed frauds are larger than caught ones: at threshold 0.3, about 185 on average against about 112.
- (add after the hourly and segment tables: riskiest hours and segments)

## Recommended threshold
Provisional: 0.5, because recall barely drops from 0.3 while precision and false alarms improve. Final recommendation in Week 4.

## Status
| Week | Deliverable | Status |
|---|---|---|
| 1 | Python notebooks, scored data, Week 1 report | Done |
| 2 | SQL analysis | Next |
| 3 | Excel statistical analysis | Pending |
| 4 | Dashboard, final report, video | Pending |

