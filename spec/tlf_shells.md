# Table shells

Every table is made from ADaM datasets only; no table reads SDTM. Programs read data only with `read_adam()`
(SAP 3.1). Decimals and rounding follow SAP 11. Shells show the layout, with `xx` in place of numbers.
N is the number of subjects of the arm in the population of the table.

Footnotes of every table: the population; "Simulated data from a fictional study."

**Footnote of every efficacy table (14.2.x), word for word:**
"Simulated data from a fictional study. The analysis method was chosen after the data had been seen."

## 14.1.1 Subject disposition

- Datasets: ADSL. Population: all screened subjects.
- Percentages: screen failures, of the screened subjects; all other rows, of the randomized subjects.

| | FICT-001 10 mg (N=xx) | Placebo (N=xx) | Total |
|---|---|---|---|
| Screened | | | xx |
| Screen failures, n (%) | | | xx (xx.x) |
| &nbsp;&nbsp;*each value of `SCRFREAS`* | | | xx (xx.x) |
| Randomized (`FASFL` = "Y") | xx | xx | xx |
| Treated (`SAFFL` = "Y"), n (%) | xx (xx.x) | xx (xx.x) | xx (xx.x) |
| Completed the study, n (%) | xx (xx.x) | xx (xx.x) | xx (xx.x) |
| Discontinued the study, n (%) | xx (xx.x) | xx (xx.x) | xx (xx.x) |
| &nbsp;&nbsp;*each value of `DCSREAS`* | xx (xx.x) | xx (xx.x) | xx (xx.x) |

## 14.1.2 Demographic and baseline characteristics

- Datasets: ADSL. Population: `FASFL` = "Y". Columns: `TRT01P` and Total. No tests.
- Continuous rows: n; mean (SD); median; minimum, maximum. Categorical rows: n (%).

| Row | Variable |
|---|---|
| Age (years) | `AGE` |
| Sex | `SEX` |
| Race | `RACE` |
| Ethnicity | `ETHNIC` |
| Country | `COUNTRY` |
| Height (cm) | `HEIGHTBL` |
| Weight (kg) | `WEIGHTBL` |
| Body mass index (kg/m²) | `BMIBL` |
| Baseline TNSS (0-12) | `TNSSBL` |

## 14.1.3 Exposure and compliance

- Datasets: ADEX; ADSL for N. Population: `SAFFL` = "Y". Columns: `TRTA`.
- Rows, for `TRTDUR`, `TABTAKEN` and `COMPL`: n; mean (SD); median; minimum, maximum.
- Footnote: "Compliance = 100 x tablets taken / expected tablets (days of double-blind treatment x 1 tablet per day)."

## 14.2.1 Change from baseline in TNSS at Week 4: ANCOVA

- Datasets: ADTNSS; ADSL for N. Population: `FASFL` = "Y". Records: `PARAMCD` = "TNSSTOT", `AVISITN` = 4, `ANL01FL` = "Y". Columns: `TRTP`.

| | FICT-001 10 mg (N=xx) | Placebo (N=xx) |
|---|---|---|
| n | xx | xx |
| Baseline, mean (SD) | xx.x (xx.xx) | xx.x (xx.xx) |
| Week 4, mean (SD) | xx.x (xx.xx) | xx.x (xx.xx) |
| Change from baseline, mean (SD) | xx.x (xx.xx) | xx.x (xx.xx) |
| Adjusted mean change (SE) | xx.x (xx.xx) | xx.x (xx.xx) |
| Difference from placebo (SE) | xx.x (xx.xx) | |
| 95 % confidence interval | (xx.x, xx.x) | |
| p-value (two-sided) | x.xxxx | |

- Footnotes: "ANCOVA with treatment, baseline TNSS and site. Adjusted means give each site the same weight. Observed Week 4 values only."; the
  efficacy footnote.

## 14.2.2 Sensitivity analysis: early termination value for missing Week 4

- As 14.2.1, with `ANL02FL` = "Y" in place of `ANL01FL`.
- Footnotes: "For subjects without a Week 4 visit, the value of the early termination visit is used (LOCF)."; the model footnote of 14.2.1
  without its last sentence; the efficacy footnote.

## 14.2.3 TNSS total and individual symptoms by visit

- Datasets: ADTNSS; ADSL for N. Population: `FASFL` = "Y". Records: `ANL01FL` = "Y". Columns: `TRTP`.
- For each `PARAM` (total first, then the 4 symptoms) and each `AVISIT` (Baseline, Week 2, Week 4): n; mean (SD); median; minimum, maximum of
  `AVAL`; and the same for `CHG` after baseline.
- Footnotes: "Observed values. Early termination visits are not shown."; the efficacy footnote.

## 14.3.1.1 Overview of treatment-emergent adverse events

- Datasets: ADAE; ADSL for N. Population: `SAFFL` = "Y". Records: `TRTEMFL` = "Y". Columns: `TRTA`. Cells: subjects, n (%).

| Row | Condition |
|---|---|
| Number of events (count, no percentage) | all records |
| Any treatment-emergent adverse event | at least one record |
| Serious | `AESER` = "Y" |
| Related to study drug | `AEREL` = "RELATED" |
| Leading to withdrawal of study drug | `AEACN` = "DRUG WITHDRAWN" |

- Footnote: "Treatment-emergent: an adverse event that starts on or after Day 1." This footnote is in all 14.3.1.x tables.

## 14.3.1.2 Treatment-emergent adverse events by system organ class and preferred term

- Datasets, population, records and columns as 14.3.1.1. Cells: subjects, n (%); a subject counts once per row.
- Rows: any event; each `AEBODSYS`; within it, each `AEDECOD`. Order: by the number of subjects in the FICT-001 column, from high to low;
  ties in alphabetical order.
- Footnote: "Coded with an invented dictionary. MedDRA is not used."

## 14.3.1.3 Treatment-emergent adverse events by maximum severity and by relationship

- Datasets, population, records and columns as 14.3.1.1. Cells: subjects, n (%).
- Rows: any event; maximum severity (`ASEVN`: mild, moderate, severe); relationship (related, not related).
- Footnote: "Each subject is counted once, at the highest severity. A subject with at least one related event is counted as related."

## 14.3.5 Vital signs by visit

- Datasets: ADVS; ADSL for N. Population: `SAFFL` = "Y". Records: `ANL01FL` = "Y". Columns: `TRTA`.
- Layout as 14.2.3, for each `PARAM`.
- Footnote: "Observed values. Early termination visits are not shown."
