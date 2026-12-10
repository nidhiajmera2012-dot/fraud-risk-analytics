# Week 3 Statistical Findings

## 1. Reconciliation
After importing `transactions_scored.csv` (`tblTxn`) and `segment_profile.csv` (`tblSegment`) into `excel/Fraud_Statistical_Analysis.xlsx`, the workbook reconciles exactly with the Week 1 and Week 2 golden numbers: `283,726` transactions, `473` fraud cases, and `58,591.39` in total fraud loss across `20` behavioural risk segments (`BRS-01` to `BRS-20`).

## 2. Two-tailed Z-test: fraud vs legitimate transaction amount
To test whether fraudulent charges differ in size from legitimate charges, I ran a two-tailed two-sample Z-test at significance level $\alpha = 0.05$:

- **Null hypothesis ($H_0$):** $\mu_{\text{fraud}} = \mu_{\text{legit}}$ (mean transaction amount is equal across both groups).
- **Alternative hypothesis ($H_1$):** $\mu_{\text{fraud}} \neq \mu_{\text{legit}}$ (mean transaction amounts differ).

Both groups are large (`283,253` legitimate rows and `473` fraud rows), so by the Central Limit Theorem the sampling distribution of each sample mean is approximately normal despite the heavy right skew in `amount`. Because the two groups have unequal variances, I used the unpooled (Welch-style) standard error.

| Metric | Legitimate (`0`) | Fraud (`1`) | Combined / Test Output |
|---|---|---|---|
| Sample size ($n$) | 283,253 | 473 | Total = 283,726 |
| Mean amount | `[B3]` | `[C3]` | Diff (`C3 - B3`) = `[B8]` |
| Standard deviation ($s$) | `[B4]` | `[C4]` | Unpooled SE = `[B9]` |
| Median amount | `[B5]` | `[C5]` | — |
| Z-statistic | — | — | `[B10]` |
| Z-critical (two-tailed, $\alpha=0.05$) | — | — | `1.9600` (`[B11]`) |
| P-value (two-tailed) | — | — | `[B12]` *(write `p < 0.000001` if `< 1e-6`)* |
| 95% confidence interval | — | — | `[B13]` to `[B14]` |
| Decision | — | — | `[B15]` |
| Effect size (Cohen's $d$) | — | — | `[B16]` |

**Plain-English interpretation (for Fraud Operations).** At the 5% significance level, fraudulent transactions have a `[higher / lower]` average amount than legitimate transactions (`[C3]` vs `[B3]`, a difference of `[B8]`, 95% CI `[B13]` to `[B14]`, `p = [B12]`), so we `[reject / fail to reject]` the null hypothesis that both groups have the same mean amount. However, because the dataset contains over 283,000 rows, even a modest dollar difference produces a small p-value while Cohen's $d$ (`[B16]`) shows `[a small / moderate]` practical effect size. In practice, transaction amount alone does not cleanly separate fraud from legitimate spending and works best when combined with the model's risk score and segment profile.

## 3. Mean versus median and rule design
Comparing the mean (`B3`, `C3`) against the median (`B5`, `C5`) shows how strongly skewed transaction amounts are:

- **Legitimate transactions:** The mean (`[B3]`) is substantially higher than the median (`[B5]`), because most everyday card purchases are small while a small tail of high-value purchases (up to `25,691.16`) pulls the average upward.
- **Fraudulent transactions:** Comparing the fraud mean (`[C3]`) with the fraud median (`[C5]`) shows whether fraudulent charges are concentrated in smaller test purchases or pulled upward by occasional high-value hits.
- **Implication for fraud rules:** Because the mean and median diverge, a significant difference in means does not describe a typical transaction. Setting a single hard dollar cut-off would either miss low-dollar fraud or create unnecessary friction on legitimate high-value orders. Fraud rules should instead use **amount bands** alongside risk scores, high-risk hours (`2–5`), and high-lift segments (`BRS-17`, `BRS-03`, `BRS-11`, `BRS-13`).
- **Log-transformed check (`LN(amount + 1)`):** Repeating the Z-test on `LN(amount + 1)` reduces the pull of extreme outliers and checks whether the difference holds across the bulk of the distribution (`[note whether conclusion holds on log scale]`).

## 4. Risk score threshold comparison (`Top50` KPI panel)
Using the `Top50` engine (`Risk segment = All`), changing the minimum risk score threshold (`B2`) between `30`, `50`, and `70` (corresponding to probability thresholds `0.3`, `0.5`, and `0.7`) shows the operational trade-off between queue size, precision, recall, and prevented fraud loss (out of `473` total frauds and `58,591.39` total fraud loss):

| Risk score threshold (`B2`) | Flagged (`M2`) | Actual fraud (`M3`) | Precision (`M4`) | Recall (`M5`) | Fraud loss captured (`M6`) | Fraud loss missed (`M7`) | False positives (`M8`) |
|---|---|---|---|---|---|---|---|
| 30 | 445 | 394 | 88.54% | 83.30% | 43,995.21 | 14,596.18 | 51 |
| 50 | 428 | 391 | 91.36% | 82.66% | 43,983.36 | 14,608.03 | 37 |
| 70 | 415 | 385 | 92.77% | 81.40% | 42,701.30 | 15,890.09 | 30 |



- **Moving from 30 to 50:** Cuts false positives by `14` (`51` down to `37`, a `27.5%` drop in false alerts) and raises precision from `88.54%` to `91.36%`, while giving up only `3` fraud cases and `11.85` in captured fraud loss (`43,995.21` vs `43,983.36`).
- **Moving from 50 to 70:** Pushes precision to `92.77%` and trims false positives to `30`, but loses `6` additional fraud cases and misses an extra `1,282.06` in fraud loss (`15,890.09` missed vs `14,608.03`).
- **Operational recommendation:** A default review threshold of **`50`** gives the best balance for Fraud Operations—preserving almost all of the dollar loss protection of threshold `30` while keeping analyst false-positive workload low, with `P1` (`risk_score >= 80` and `High` segment tier) routed for immediate review.

## 5. Limitations
- **Two-day window:** The underlying capture covers only `48` hours, so thresholds and segment fraud rates reflect a short snapshot rather than multi-week seasonal patterns.
- **Skewed amount distribution:** Extreme positive skew means parametric mean comparisons are sensitive to outliers and must be read alongside medians and effect size.
- **Independence assumption:** The two-sample Z-test assumes transactions are independent, whereas coordinated fraud bursts in the same segment-hour can cluster multiple charges together.

## 6. Implications for the next steps
- Use **`50`** as the default operating threshold in the live review queue, paired with priority tiers (`P1` to `P3`) so analysts work the highest-risk, highest-value alerts first.
- Combine the statistical findings from Week 3 with the high-risk hours (`2–5`) and segments (`BRS-17`, `BRS-03`, `BRS-11`, `BRS-13`) from Week 2 in the final executive summary and dashboard.