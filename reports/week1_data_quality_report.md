# Week 1 Data Quality Report

## 1. Data audit

| check | value |
|---|---|
| rows_raw | 284807.0 |
| missing_values | 0.0 |
| duplicate_rows | 1081.0 |
| fraud_rows | 492.0 |
| fraud_rate_pct | 0.1727 |
| zero_amount_rows | 1825.0 |
| max_amount | 25691.16 |
| time_span_hours | 48.0 |
| duplicates_removed | 1081.0 |
| rows_clean | 283726.0 |
| fraud_rows_clean | 473.0 |

I removed 1,081 exact duplicate rows, leaving 283,726 transactions
and 473 fraud cases. Duplicates are removed because the same row could land in both
the training and test data, which would make the model look better than it really is.

## 2. Key ideas in plain language

**Hour_of_Day.** The `Time` column is the number of seconds since the first transaction, not a clock time.
I divide it by 3600 to get the hour since the start of capture (0 to 47) and take the remainder after dividing
by 24 to get a relative hour of day (0 to 23). Hour 0 is therefore not midnight. I also store the hour as sine
and cosine values so the model knows hour 23 is right next to hour 0.

**Behavioural Risk Segments.** The data has no customer or merchant ID, so I grouped transactions that behave
alike. I ran K-Means clustering on the 28 anonymised V features, without using the fraud label, to make 20 groups
named BRS-01 to BRS-20. Each group can then be profiled by its volume, average amount and fraud rate.

**RobustScaler.** Amounts are very skewed, with a few huge transactions. RobustScaler subtracts the median and
divides by the inter-quartile range, so those extreme values do not dominate. I fit it on the training data only,
then applied it to the test data, so nothing leaks from the test set.

**SMOTE.** Fraud is only about 0.17% of transactions, so a model can ignore it and still look accurate. SMOTE
creates new synthetic fraud examples by blending real, similar fraud cases, until fraud is 10% of the number of
legitimate cases. It is applied to the training data only, and inside the cross-validation pipeline, so the test
data stays real.

## 3. Model comparison (5-fold stratified cross-validation, out-of-fold)

| model | pr_auc | roc_auc |
|---|---|---|
| hist_gradient_boosting | 0.8477 | 0.9852 |
| logistic_regression | 0.7384 | 0.9779 |

I chose **hist_gradient_boosting** because it has the highest PR-AUC (0.8477). PR-AUC is the main
metric here because fraud is rare: ROC-AUC looks high for almost any model, while PR-AUC shows how well the
model ranks the real fraud cases. I do not report accuracy because predicting "legitimate" for everything would
score about 99.8%.

## 4. Threshold trade-off

| threshold | flagged | precision | recall | fpr | prevented_loss | missed_loss |
|---|---|---|---|---|---|---|
| 0.3 | 445.0 | 0.8854 | 0.833 | 0.00018 | 43995.21 | 14596.18 |
| 0.5 | 428.0 | 0.9136 | 0.8266 | 0.000131 | 43983.36 | 14608.03 |
| 0.7 | 415.0 | 0.9277 | 0.814 | 0.000106 | 42701.3 | 15890.09 |

Precision is the share of flagged transactions that are really fraud. Recall is the share of all fraud that is
caught. FPR is the share of legitimate transactions wrongly flagged.

## 5. My observations (write these yourself)

- TODO: what happens to recall and false positives as the threshold goes from 0.3 to 0.7?
- TODO: which hours or segments looked riskiest, and what do you think it means?
- TODO: which threshold would you pick for now, and why?
