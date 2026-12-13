# Predictive Fraud Analytics & Behavioural Risk Segmentation

## Summary
This project builds a fraud risk system for card transactions, the kind of work a payments risk
analytics team does. It scores every transaction with a fraud probability, groups transactions
into 20 behavioural risk segments, and measures what happens when the alert threshold moves.

| Week | Tool | What was done |
|---|---|---|
| 1 | Python | Data cleaning, feature engineering, segmentation and model scoring |
| 2 | MySQL 8.0 | Rolling fraud rates, volume spikes and peak fraud hours |
| 3 | Excel | Z-tests of segment fraud rates and a Top 50 ranking |
| 4 | Power BI | Three-page Risk Command Dashboard with a live threshold slider |

## Dataset
Kaggle "Credit Card Fraud Detection" (mlg-ulb/creditcardfraud): 284,807 card transactions over
about 48 hours, 492 of them fraud (0.17%). Features V1-V28 are anonymised PCA components, plus
`Time`, `Amount` and `Class`. The raw file is not committed to Git.

## Golden numbers (every week reproduces these)
| Metric | Value |
|---|---|
| Transactions (after removing 1,081 duplicates) | 283,726 |
| Fraud count | 473 |
| Total fraud loss | 58,591.39 |
| Best model | hist_gradient_boosting |
| PR-AUC / ROC-AUC (5-fold out-of-fold) | 0.8477 / 0.9852 |

## How to run
1. Create a virtual environment and install the libraries:
   `python -m venv .venv`, activate it, then `python -m pip install -r requirements.txt`
2. Download `creditcard.csv` from Kaggle and save it as `data/raw/creditcard.csv`
3. Run `notebooks/01_data_preparation.ipynb`, then `notebooks/02_risk_scoring.ipynb`
   (Restart and Run All). This recreates `data/processed/` and `models/`.
4. SQL (MySQL 8.0): run the files in `sql/` in order, from `00_schema_and_load.sql`
   to `04_reporting_views.sql`. File `00` creates the database `fraud_db` and loads the
   CSVs from `data/processed/`, so check the file paths inside it first.
   `02b_volume_spike_30day_production.sql` is the 30-day production version and is not run,
   because the dataset has no timestamps or merchant IDs.
5. Excel: open `excel/Fraud_Statistical_Analysis.xlsx` (Z-test and Top 50 sheets).
6. Dashboard: open `dashboard/Risk_Command_Dashboard.pbix` in Power BI Desktop. A PDF export is
   in the same folder.

## Project structure
```
fraud-risk-analytics/
|-- README.md
|-- requirements.txt
|-- .gitignore
|-- data/
|   |-- raw/          creditcard.csv (not committed)
|   |-- processed/    scored data and result CSVs from the notebooks and SQL
|-- notebooks/        01_data_preparation, 02_risk_scoring
|-- models/           scaler, k-means segmenter, final model (.joblib)
|-- sql/              00 to 04 SQL files (plus 02b production version)
|-- excel/            Fraud_Statistical_Analysis.xlsx
|-- dashboard/        Risk_Command_Dashboard.pbix and PDF export
|-- reports/          weekly reports, final_report.pdf, screenshots/
```

## Key findings
**Recommended threshold: 0.50.** At 0.50 the model flags 428 transactions, 91% of the alerts are
real fraud (precision 0.91), it catches 83% of all fraud (recall 0.83), and it prevents 43.98K of
the 58.59K fraud loss. Only 0.013% of genuine transactions are flagged by mistake. Lowering the
threshold to 0.05 adds 132 alerts but recovers only about 0.62K more loss, and precision falls to 0.72.

**Riskiest segments.** BRS-17 (34.9%), BRS-03 (27.5%) and BRS-11 (25.8%) have the highest rolling
fraud rates in windows with at least 30 transactions. BRS-13 reached 68.75% on only 16
transactions, so that rate is not stable. BRS-16 and BRS-03 carry the largest fraud loss.

**Riskiest hours.** Relative hours 2, 3, 4, 7 and 11 are significant after Bonferroni correction.
Hour 2 has a 1.45% fraud rate, 8.7 times the overall rate.

**Volume spikes.** All 24 spikes fall on day 2 and hold only 16 frauds in 22,271 transactions
(0.072%, below the overall 0.167%). They come from a short baseline, not from fraud attacks.

## Dashboard
| Page | Audience | Content |
|---|---|---|
| 1. Executive Overview | Head of Risk | Threshold slider, nine KPI cards, Recall and False Positive Rate trade-off curve, fraud rate by hour |
| 2. Behavioural Risk Segmentation | Segment Risk Manager | Segment table with tier colours, scatter chart, fraud loss by segment, volume spike alerts |
| 3. Transaction Drill-through | Fraud Operations Lead | Flagged transactions at the current threshold, with segment and hour filters and drill-through from pages 1 and 2 |

Hours are relative to the start of the capture window, because the data has no real timestamps.

## Limitations
- About two days of data, so volume baselines are weak.
- Only 473 fraud cases, so segment results can move with a few transactions.
- No merchant IDs or timestamps.
- Review cost per alert is an adjustable assumption, not a measured value.

## Reports
- `reports/week1_data_quality_report.md`
- `reports/week2_sql_findings.md`
- `reports/week3_statistical_findings.md`
- `reports/final_report.pdf`
- `reports/screenshots/`: evidence for each week
