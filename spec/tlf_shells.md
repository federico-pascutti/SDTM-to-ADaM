# Table shells

Every table is made from ADaM datasets only; no table reads SDTM. Programs read data only with `read_adam()`
(SAP 3.1). Decimals and rounding follow SAP 11. Shells show the layout, with `xx` in place of numbers.
N is the number of subjects of the arm in the population of the table.

Presentation conventions, also in SAP 11:

- A count of zero is shown as "0 (0.0)".
- Coded values are shown as text ("Male", "Argentina", "Adverse event"). Terms of adverse events are shown as in the data.
- Each value is rounded separately, half away from zero.

Every table has the population as first footnote, and "Simulated data from a fictional study." as last one. Texts for the population:

| Population | Footnote |
|---|---|
| Screened subjects (14.1.1) | "Population: all screened subjects." |
| `FASFL` = "Y" | "Population: full analysis set (all randomized subjects)." |
| `SAFFL` = "Y" | "Population: safety population (subjects with at least one double-blind dose)." |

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

- Reasons for screen failure and for discontinuation: in alphabetical order.
- Footnote: "Percentages: screen failures, of the screened subjects; all other rows, of the randomized subjects."

## 14.1.2 Demographic and baseline characteristics

- Datasets: ADSL. Population: `FASFL` = "Y". Columns: `TRT01P` and Total, each with its N. No tests.
- Continuous rows: n; mean (SD); median; minimum, maximum. Categorical rows: n (%).
- Categories: male, female; race and ethnicity in the order of the FDA safety tables guide; countries in alphabetical order.
  Only values in the data are shown. "Not reported" counts in the denominator.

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

- Footnotes: "ANCOVA with treatment, baseline TNSS and site. Adjusted means give each site the same weight. Observed Week 4 values only.";
  "Each value is rounded separately; the difference is computed before rounding."; the efficacy footnote.
- Adjusted means: at the mean baseline TNSS of the subjects in the analysis.

## 14.2.2 Sensitivity analysis: early termination value for missing Week 4

- As 14.2.1, with `ANL02FL` = "Y" in place of `ANL01FL`.
- Footnotes: "For subjects without a Week 4 visit, the value of the early termination visit is used (LOCF)."; the model footnote of 14.2.1
  without its last sentence; "Each value is rounded separately; the difference is computed before rounding."; the efficacy footnote.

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

- Footnotes: "Cells: subjects, n (%), except the number of events."; "Treatment-emergent: an adverse event that starts on or after Day 1."
  The second footnote is in all 14.3.1.x tables.

## 14.3.1.2 Treatment-emergent adverse events by system organ class and preferred term

- Datasets, population, records and columns as 14.3.1.1. Cells: subjects, n (%); a subject counts once per row.
- Rows: any event; each `AEBODSYS`; within it, each `AEDECOD`. Order: by the number of subjects in the FICT-001 column, from high to low;
  ties in alphabetical order.
- Footnotes: "Cells: subjects, n (%)."; "Coded with an invented dictionary. MedDRA is not used."

## 14.3.1.3 Treatment-emergent adverse events by maximum severity and by relationship

- Datasets, population, records and columns as 14.3.1.1. Cells: subjects, n (%).
- Rows: any event; maximum severity (`ASEVN`: mild, moderate, severe); relationship (related, not related).
- Footnotes: "Cells: subjects, n (%)."; "Each subject is counted once, at the highest severity. A subject with at least one related event is counted as related."

## 14.3.5 Vital signs by visit

- Datasets: ADVS; ADSL for N. Population: `SAFFL` = "Y". Records: `ANL01FL` = "Y". Columns: `TRTA`.
- Layout as 14.2.3, for each `PARAM`.
- Footnote: "Observed values. Early termination visits are not shown."
