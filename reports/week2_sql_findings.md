# Week 2 SQL Findings

## 1. Reconciliation
After loading the scored data into MySQL 8, the totals match the Python golden numbers
exactly: 283,726 transactions, 473 fraud cases and 58,591.39 total fraud loss. The
segment table also reconciles (20 segments, same totals). I also validated the rolling
fraud rate for segment BRS-13 by recomputing it in Python from the CSV: txn_3h,
fraud_3h and rolling_3h_fraud_rate matched the SQL row for row.

## 2. Top segments by peak rolling 3-hour fraud rate
A rolling rate is only meaningful if the window holds enough transactions, so I ranked
windows with at least 30 transactions.

| Segment | Hour index | Transactions (3h) | Frauds | Rolling rate |
|---|---|---|---|---|
| BRS-17 | 28 | 43 | 15 | 34.9% |
| BRS-03 | 28 | 51 | 14 | 27.5% |
| BRS-11 | 7 | 128 | 33 | 25.8% |

Even the lowest of these is far above the overall fraud rate of 0.167%. BRS-11 at hour 7
is the most reliable of the three because it has the largest volume. Without the volume
filter, BRS-13 tops the list (100% at hour 30 on 3 transactions, 68.75% at hour 3 on
16 transactions). Those are real bursts, but too small to treat as stable rates, so I
report them as short bursts only. The peaks of BRS-17, BRS-03 and BRS-13 fall at hour
index 27-30 and 3-7, which are relative hours 3-7 of each day, so several segments peak
in the same part of the day.

## 3. Volume spikes
The spike query (current hour at least 4x the trailing 24-hour average, with at least
20 transactions) flagged 24 segment-hours: BRS-01 (7), BRS-13 (6), BRS-02 (5),
BRS-06 (5) and BRS-18 (1). All fall in hour index 24-36, so all are on day 2.
18 of them are also at least 4x the same hour the day before; 6 (five from BRS-06 and
the BRS-18 spike) are spikes against the baseline only.

Together these hours hold 22,271 transactions and only 16 frauds, a rate of 0.072%,
well below the overall 0.167%. None of them looks like a fraud-driven spike.

To understand why they appear, I counted transactions per segment per day. BRS-01,
BRS-13, BRS-02 and BRS-06 have 67-94% of their transactions on day 2 (for example,
BRS-01 has 1,720 on day 1 and 28,094 on day 2). Their trailing baseline is therefore
very small, and the ratio becomes large once the segment becomes active. I read these
spikes as volume shifts at the day boundary rather than attacks. A likely reason is that
the anonymised V features partly follow time, so K-Means grouped some transactions by
day, but I have not tested that. BRS-18 is the exception: it is mostly a day-1 segment,
with a single spike at hour 30.

This also shows the weakness of a short baseline. The production version (02b) uses a
30-day baseline and requires at least 14 active days of history, so it would not flag
a segment that has only just started trading.

## 4. Statistically elevated hours
I tested each relative hour of day against the overall fraud rate with a Z-score. Because
24 hours are tested at once, some would look unusual by chance, so I also applied a
Bonferroni correction: the cut-off rises from 1.96 to 3.08.

| Relative hour | Transactions | Frauds | Fraud rate | Lift | Z-score | Result |
|---|---|---|---|---|---|---|
| 2 | 3,308 | 48 | 1.451% | 8.70x | 18.11 | Bonferroni |
| 4 | 2,204 | 23 | 1.044% | 6.26x | 10.09 | Bonferroni |
| 11 | 16,781 | 53 | 0.316% | 1.89x | 4.74 | Bonferroni |
| 3 | 3,487 | 17 | 0.488% | 2.92x | 4.64 | Bonferroni |
| 7 | 7,233 | 23 | 0.318% | 1.91x | 3.15 | Bonferroni (just) |
| 5 | 2,988 | 11 | 0.368% | 2.21x | 2.70 | 95% only |

Hours 2-5 are the quietest hours by volume but have the highest fraud rates, up to 8.7
times the overall rate. Hour 11 is significant mainly because of its large volume, with
a modest lift. Hour 7 only just passes the Bonferroni cut-off. The busiest hours, 10
and 22, are significantly below normal (Z = -3.73 and -3.29), so fraud is spread thinner
when legitimate traffic is high.

This agrees with the rolling-rate results in section 2: the riskiest windows sit in the
same part of the day. The dataset gives time only as seconds since the first
transaction, so these are relative hours and not clock times.

## 5. RANGE versus ROWS
A ROWS frame counts physical rows; a RANGE frame uses the value of the ORDER BY column.
My rolling query is aggregated by hour, and a segment has no row for an hour with no
transactions. For BRS-13 at hour 3 there is no row for hour 1, so the window shows 16
transactions: hour 2 (8) plus hour 3 (8). RANGE covers hour values 1 to 3, which is
exactly three hours. A ROWS frame would instead take the previous two existing rows,
hours 0 and 2, and reach back to hour 0 (46 transactions), giving 62. That is wider than
three hours and would overstate the volume. The spike query is different: it builds a
complete 48-hour grid first, so every hour has a row and ROWS is safe there.

## 6. Limitations
- The data covers only two days, so there is no weekly pattern or long history.
- Time is relative to the start of the capture, so hours are not clock times.
- Only 473 frauds exist, so small segment-hour windows are noisy; I filtered by volume.
- Segments came from K-Means on anonymised features, and some are day-skewed, which
  distorts the short-baseline spike test.
- The Z-test assumes transactions are independent, which may not hold for real fraud rings.

## 7. Implications for the next steps
- The dashboard should show rolling rates together with their volume, so small windows
  are not mistaken for reliable ones.
- Hours 2-5 and the high-lift segments (BRS-17, BRS-03, BRS-11, BRS-13) are the focus for
  the threshold and risk discussion in the final report.
- Week 3 tests statistically whether fraud amounts differ from legitimate amounts.