# Statistical analysis plan: FICT-RHI-201

Everything in this study is fictional: the sponsor, the drug, the sites and the subjects. All data are simulated.

## 1. Status of this plan

**This plan was written after the data had been seen.** The study data already existed, and the mean TNSS of each arm at each visit
was known before the analysis method was chosen. It is not a prespecified, blinded analysis, and its p-values do not support any
claim about a drug. Every efficacy table carries this footnote:

> Simulated data from a fictional study. The analysis method was chosen after the data had been seen.

The study protocol says that no efficacy analysis is part of the original project. The efficacy analysis of this plan was added to
show the full chain from SDTM to report tables.

### How each rule is supported

| Mark | Meaning |
|---|---|
| P + section | Study protocol, `study/protocol_summary.md` of SDTM-error-sim at commit `a498ecb` |
| S | Other study file of the same commit (mapping specification or CRF specification) |
| G | Published standard or guidance (section 12) |
| D | Decision by Federico Pascutti, 2026-12-31, where the protocol does not define the rule |

## 2. Objective and endpoint

Compare FICT-001 10 mg with placebo in the change from baseline in the Total Nasal Symptom Score (TNSS) at Week 4.

- P5, line 99: "Endpoint for this simulation: change from baseline (V2) in TNSS at V4. No efficacy analysis is part of the project."
- P5, line 96: "TNSS = sum of the four scores, 0 to 12."

The FDA guidance on allergic rhinitis (section VI.A) describes another primary endpoint: "the change from baseline in the reflective
total nasal symptom score (TNSS) averaged over the entire double-blind treatment period". This plan follows the protocol. The
protocol defines no estimand.

## 3. General rules

### 3.1 Data flow

**No table reads SDTM. Every table is made from ADaM datasets only.** (D) Anything that a table shows must exist in an ADaM dataset,
with its derivation in `spec/adam_spec.csv`. For example, the reason for screen failure is derived in ADSL from SDTM IE.

- Table programs are in `R/tables/`. They read data only with `read_adam()` (`R/read_adam.R`), which takes a dataset name, not a path,
  and opens files in `data/adam/` only.
- A test fails if a program in `R/tables/` uses any other function that reads data, such as `read_xpt()`, `read_sdtm()`, `readRDS()`,
  `read.csv()` or `load()`. The test compares the parsed code with a list of reading functions (`R/check_table_sources.R`), so it does
  not depend on how a path is written. A package with a reading function that is not in the list must be added to it.

### 3.2 Reference date and study days

P2, line 39: "Day 1 is the day of the first double-blind dose. There is no Day 0."

- `ADSL.TRTSDT` is the date of the first double-blind dose. The placebo run-in is not counted: ADaMIG 1.3 states that `TRTSDT` "is not
  required to have the same value as the SDTM DM variable RFXSTDTC".
- **`TRTSDT` is the reference date of every study day in ADaM** (`ADY`, `ASTDY`, `AENDY`): date − `TRTSDT` + 1 on or after `TRTSDT`, and
  date − `TRTSDT` before it.
- `TRTEMFL` uses Day 1 of the protocol. In these data, Day 1, `ADSL.TRTSDT` and `DM.RFSTDTC` are the same date for every subject.
- If `TRTSDT` and `RFSTDTC` differ for any subject, or only one of them is missing, the program stops with an error. It never goes on
  with one of the two dates. This is checked when ADSL is made and again before `TRTEMFL` is derived.

### 3.3 Visits

Visits are analyzed as planned visits: `AVISIT` comes from SDTM `VISIT`. The protocol windows are used as a check. (P2)

| AVISITN | AVISIT | SDTM VISIT | Window (study days) |
|---|---|---|---|
| 1 | Screening | SCREENING | -9 to -5 |
| 2 | Baseline | BASELINE | 1 |
| 3 | Week 2 | WEEK 2 | 12 to 18 |
| 4 | Week 4 | WEEK 4 | 26 to 32 |
| 90 | Early Termination | EARLY TERMINATION | any day after V2 |

All visits in the data are inside their window. No rule exists for a visit outside it, so the program stops if one appears.

### 3.4 Baseline

- **TNSS:** the value at V2. (P5, line 99)
- **Vital signs:** the value at V2, for consistency with the TNSS. (D)
- **Height and weight:** the value at V1. P3, line 61: "Height and weight (standing) at V1 only."

The SDTM flags `QSLOBXFL` and `VSLOBXFL` are not used: they mark V1, the last visit before the placebo run-in.

`CHG` = `AVAL` − `BASE`. It is filled only on records after baseline; ADaMIG 1.3 leaves the other records to the producer.

### 3.5 Missing data

No value is imputed except as stated in sections 7.3 (Week 4 TNSS, sensitivity analysis) and 8.2 (partial start dates of adverse
events).

### 3.6 Data checks that stop the program

No rule exists for these cases, or they show an error in the data. The program stops with an error and writes no result. None of these
checks stops with the data of this study, and none changes a value. (D) A test compares this list with the programs.

| Data | Check | Message |
|---|---|---|
| Input | The file is not listed in the manifest | "Not in MANIFEST.csv" |
| Input | The file is missing | "Missing input file" |
| Input | The SHA-256 of the file is not that of the manifest | "SHA-256 differs from MANIFEST.csv" |
| Input | The number of records is not that of the manifest | "Number of records differs from MANIFEST.csv" |
| ADSL, ADAE | `TRTSDT` and `RFSTDTC` differ, or only one of them is missing (3.2) | "TRTSDT is not equal to RFSTDTC" |
| ADSL, ADAE | ADSL and DM do not have the same subjects, once each | "ADSL and DM do not have the same subjects, once each" |
| ADSL | A screen failure does not have exactly one record in IE, or another subject has one (5.1) | "IE must have exactly one record for each screen failure and none for other subjects" |
| ADSL | An arm is not FICT-001 10 mg or PLACEBO | "Unknown arm" |
| ADSL | The start or end date of a double-blind dose is partial or missing | "Partial or missing double-blind dose date" |
| ADSL | A disposition event has no term, in a randomized subject or in a screen failure | "Disposition event without a term" |
| ADSL | A randomized subject has no disposition event, or a subject who was not randomized has one other than SCREEN FAILURE | "Every randomized subject, and no other, must have a disposition event other than SCREEN FAILURE" |
| ADTNSS, ADVS | A visit date is partial or missing | "Partial or missing visit date" |
| ADTNSS, ADVS | A visit is not one of the planned visits (3.3) | "Unknown visit" |
| ADTNSS, ADVS | A visit is outside its window (3.3) | "Visit outside its window" |
| ADTNSS | A subject has neither a Week 4 nor an early termination record for a parameter (7.3) | "No Week 4 and no Early Termination record" |
| ADAE | A subject with an adverse event is not in ADSL | "Adverse event of a subject who is not in ADSL" |
| ADAE | The month of a start date is missing (8.2) | "Start date without a month" |
| ADAE | A start date has no day, and its month is not after the month of Day 1 (8.2) | "Partial start date not after the month of Day 1" |
| ADAE | An end date is partial (8.2) | "Partial end date" |
| ADAE | The severity is missing, or is not mild, moderate or severe | "Missing or unknown severity" |
| ADEX | A bottle was returned but not dispensed; all bottles are checked, also those of the run-in | "Bottle returned but not dispensed" |
| ADEX | A double-blind bottle has no dispensed or no returned count (6) | "Double-blind bottle without a count" |
| ADEX | A subject has no double-blind bottle | "No double-blind bottle" |
| Tables | A value used in the analysis of covariance is missing | "Missing value in the analysis of covariance" |
| Tables | A reason for discontinuation has no label for the table | "Reason for discontinuation without a label" |
| Tables | A coded value has no label for the table | "Value without a label in" |
| Tables | A preferred term is in more than one system organ class | "A preferred term is in more than one system organ class" |

The programs also stop when two records are found where one is expected, and when a dataset does not agree with the specification.

## 4. Analysis populations

The protocol defines none.

| Population | Flag | Definition | Subjects | Support |
|---|---|---|---|---|
| Full analysis set | `FASFL` | All randomized subjects, in the arm to which they were randomized | 60 | D; ICH E9 5.2.1 |
| Safety | `SAFFL` | Subjects with at least one double-blind dose, by the treatment received | 60 | D; ICH E9 6.3 |

Both flags are "N" for the 4 screen failures. Subject 101-015 took only the run-in placebo and is in neither population. In these
data, both populations hold the same 60 subjects, and every subject received the treatment assigned.

There is no per-protocol population. (D)

## 5. Disposition and baseline characteristics

### 5.1 Disposition

The table shows the 64 screened subjects, the screen failures by reason, the randomized subjects, and those who completed or
discontinued, by reason.

- `EOSSTT` is COMPLETED or DISCONTINUED, from the disposition event in DS.
- For screen failures, `EOSSTT`, `EOSDT` and `DCSREAS` are blank, and `ARMNRS` = "SCREEN FAILURE". (D) Discontinued subjects are therefore
  randomized subjects only.
- `SCRFREAS` holds the reason for screen failure: the code and the text of the criterion in SDTM IE, for example "E2: Use of a
  prohibited medication within its washout period before V1". Neither ADaMIG 1.3 nor admiral 1.6.1 has a variable for it. (D) Each
  screen failure has one criterion; the program stops if a subject has more than one.

### 5.2 Demographic and baseline characteristics

Age, sex, race, ethnicity, country, height, weight, body mass index and baseline TNSS, for the full analysis set. No test compares the
arms.

- Body mass index = weight (kg) / height (m)². The protocol does not mention it. (D; the FDA safety tables guide names it as an optional
  characteristic)
- No age groups: the protocol defines none. (D)

## 6. Exposure and compliance

P1, line 20: "FICT-001 10 mg, oral H1 antihistamine, one tablet once daily"; line 21: "Matching placebo tablet".

| Parameter | Definition |
|---|---|
| `TRTDUR` | Last double-blind dose − first double-blind dose + 1, in days |
| `TABTAKEN` | Tablets dispensed − tablets returned, over all double-blind bottles |
| `COMPL` | 100 × `TABTAKEN` / expected tablets, where expected tablets = `TRTDUR` × 1 tablet per day |

- The CRF specification gives "Compliance = (dispensed - returned) / expected days" (S). It is equal to the rule above only because the
  dose is one tablet per day. This plan uses expected tablets. (D)
- The whole double-blind period is one interval. (D)
- Double-blind bottles are those dispensed at V2 and V3. The run-in bottle, returned at V2, is not counted.
- The program stops if a double-blind bottle has no returned count.
- No compliance threshold is applied: the 80 % limit of the protocol is an eligibility criterion for the run-in (P4, criterion I6).

## 7. Efficacy

### 7.1 Primary analysis

Analysis of covariance (ANCOVA) of the change from baseline in total TNSS at Week 4, in subjects of the full analysis set with an
observed Week 4 value (`ANL01FL` = "Y"): 58 subjects, 30 on FICT-001 and 28 on placebo. (D)

- **Model:** `CHG` = treatment + baseline TNSS + site. Treatment and site are factors; baseline TNSS is continuous. No interaction.
- **Results:** adjusted mean and standard error of each arm, difference FICT-001 − placebo with its standard error, 95 % confidence
  interval and p-value.
- **Test:** two-sided, at the 5 % level. (D) ICH E9 3.5: "Conventionally the probability of type I error is set at 5% or less".
- **Adjusted means** give each site the same weight. (D) This does not affect the difference between arms, because the model has no
  interaction.
- **Adjusted means are calculated at the mean baseline TNSS of the subjects in the analysis.** (D) This is the default of the emmeans
  package and of LSMEANS in SAS. It does not affect the difference between arms either.

**Why site is in the model.** The protocol does not use the word "stratified". P1, line 23: "1:1, blocks of 4 within each site".
Randomizing in blocks within each site makes site a stratification factor, and the SDTM records it as one (`TS`, `STRATFCT` = SITE).
FDA guidance on covariates, section III.A: "A covariate adjustment model should generally include strata variables and can also include
covariates not used for stratifying randomization."

**Standard error.** The nominal standard error of the model is used. (D) FDA guidance on covariates, section III.B: "Nominal standard
errors are often the default method in most statistical software packages. Even if the model is incorrectly specified, they are
acceptable in two arm trials with 1:1 randomization." The study has two arms randomized 1:1; the analysis has 30 and 28 subjects. The
same section recommends "that the standard error computation account for stratified randomization": site is in the model.

### 7.2 Total score with missing items

If any of the 4 items is missing at a visit, there is no total score for that visit. (D) The protocol does not define this case. The
rule is the one used to build the SDTM (S): "TNSSTOT only when all 4 items are present at the visit, else no total record". In these data
the 4 items are present in all 244 combinations of subject and visit.

### 7.3 Sensitivity analysis: subjects without Week 4

Two placebo subjects stopped early and have no Week 4 visit: 102-006 (last visit on Day 7) and 103-017 (Day 24). Both have an early
termination visit, which has the V4 assessments (P2, line 41).

The analysis of section 7.1 is repeated in all 60 subjects of the full analysis set (`ANL02FL` = "Y"). For these two subjects, one record per
parameter is added with the value of the early termination visit, `AVISIT` = "Week 4" and `DTYPE` = "LOCF". (D) ADaM Controlled
Terminology 2026-09-25 defines LOCF as "A data derivation or imputation technique which sets the analysis value on the record to the
subject's previous non-missing value."

ICH E9 5.3 states that "no universally applicable methods of handling missing values can be recommended". A value from Day 7 is a weak
substitute for Week 4: this analysis shows how much the result depends on the two subjects, not a better estimate.

### 7.4 Descriptive summaries

Observed value and change from baseline at Baseline, Week 2 and Week 4, for the total score and each of the 4 symptoms, without tests. The
FDA guidance on allergic rhinitis (VI.A) suggests presenting the individual symptoms.

## 8. Safety

Safety tables use the safety population and the treatment received.

### 8.1 Treatment-emergent adverse events

P7, line 120: "Treatment-emergent: an adverse event that starts on or after Day 1."

`TRTEMFL` = "Y" when `ASTDT` is on or after Day 1. Two points are not in the protocol:

- **No end limit is stated.** The protocol only says (line 118): "Adverse events are collected from informed consent until V4 / ET." The rule is
  read literally: the 5 events that start one day after the last dose are treatment-emergent.
- **Events that start before Day 1 and get worse are not mentioned.** They are not treatment-emergent here. (D) In these data
  worsening cannot be assessed: 5 events that started before Day 1 continue on Day 1, but SDTM AE holds one severity per event.

This is narrower than three published definitions, which include worsening:

- ICH E9, glossary, "Treatment Emergent": "An event that emerges during treatment having been absent pre-treatment, or worsens relative
  to the pre-treatment state."
- ICH E3, 12.2.2: "'treatment emergent signs and symptoms' (TESS; those not seen at baseline and those that worsened even if present at
  baseline)".
- FDA safety tables guide, 2.2: "TEAE is defined as the occurrence of an AE or worsening of an existing AE during or after the first
  treatment."

### 8.2 Partial start dates

A start date with a known month and an unknown day is set to the first day of that month, with `ASTDTF` = "D". (D) Two events are
affected (101-005 and 102-005); both have `AESTDTC` = "2025-10" and Day 1 in September 2025. Any day of October is after Day 1, so **the
imputation does not change whether they are treatment-emergent**.

If the month of a partial date is not after the month of Day 1, the imputed day could decide the flag. No rule is defined for that
case, nor for a missing month or a partial end date: the program stops.

### 8.3 Counting

- Percentages use the number of subjects of the arm in the safety population. A subject counts once in each row, whatever the number of
  events.
- **By severity:** each subject counts once, at the highest severity. (D; the FDA safety tables guide uses "Maximum severity")
- **By relationship:** a subject with at least one related event counts as related; the others count as not related.
- Terms are coded with an invented dictionary: every term starts with "FAKE". MedDRA is not used.
- No test or risk difference compares the arms.

### 8.4 Vital signs

Observed value and change from baseline at Baseline, Week 2 and Week 4 for systolic and diastolic blood pressure, pulse and temperature.
No limits are applied to mark notable values. (D)

## 9. Analysis datasets

| Dataset | Structure | Records | Keys |
|---|---|---|---|
| ADSL | One per screened subject | 64 | STUDYID, USUBJID |
| ADTNSS | BDS: one per subject, parameter, analysis visit and derivation type | 1205 | STUDYID, USUBJID, PARAMCD, AVISITN, DTYPE |
| ADVS | BDS: one per subject, parameter and analysis visit | 956 | STUDYID, USUBJID, PARAMCD, AVISITN |
| ADAE | OCCDS: one per adverse event | 89 | STUDYID, USUBJID, AESEQ |
| ADEX | BDS: one per subject and parameter | 180 | STUDYID, USUBJID, PARAMCD |

ADTNSS and ADVS hold the full analysis set and the safety population, respectively, with all their visits. Records of screen failures
stay in SDTM only. Dataset labels are in `spec/adam_datasets.csv`, variables and rules in `spec/adam_spec.csv`, and
parameters in `spec/adam_parameters.csv`.

## 10. Tables

Contents are in `spec/tlf_shells.md`. Numbers follow ICH E3, section 14.

| Table | Title | Dataset |
|---|---|---|
| 14.1.1 | Subject disposition | ADSL |
| 14.1.2 | Demographic and baseline characteristics | ADSL |
| 14.1.3 | Exposure and compliance | ADEX |
| 14.2.1 | Change from baseline in TNSS at Week 4: ANCOVA | ADTNSS |
| 14.2.2 | Sensitivity analysis: early termination value for missing Week 4 | ADTNSS |
| 14.2.3 | TNSS total and individual symptoms by visit | ADTNSS |
| 14.3.1.1 | Overview of treatment-emergent adverse events | ADAE |
| 14.3.1.2 | Treatment-emergent adverse events by system organ class and preferred term | ADAE |
| 14.3.1.3 | Treatment-emergent adverse events by maximum severity and by relationship | ADAE |
| 14.3.5 | Vital signs by visit | ADVS |

Column totals and percentages also use ADSL. ICH E3 keeps 14.3.2 to 14.3.4 for listings and narratives, which are out of scope.

## 11. Presentation

- Columns: FICT-001 10 mg, then Placebo. Tables 14.1.1 and 14.1.2 also have a Total column.
- Decimals (D), where *d* is the number of decimals of the collected value:

| Statistic | Decimals |
|---|---|
| Minimum, maximum | *d* |
| Mean, median, adjusted mean, difference, confidence limits | *d* + 1 |
| Standard deviation, standard error | *d* + 2 |
| Percentage | 1 |
| p-value | 4; "<0.0001" when smaller |

- *d* is 0 for age, TNSS, blood pressure, pulse, height, treatment duration and tablets; 1 for weight and temperature. Body mass index and
  compliance are calculated, not collected, and use *d* = 1.
- Values are rounded only for display, half away from zero. Each value is rounded separately, so a difference can look different from the
  subtraction of the values shown. Tables 14.2.1 and 14.2.2 have a footnote on this. (D)

Other conventions (D):

- A count of zero is shown as "0 (0.0)".
- In 14.1.1, the reasons for screen failure and for discontinuation are in alphabetical order.
- Coded values are shown as text, for example "Male" for M and "Argentina" for ARG. Terms of adverse events are shown as in the data.
- In 14.1.2, categories have a fixed order: sex, male first; race and ethnicity, the order of the FDA safety tables guide;
  country, alphabetical. Only values in the data are shown. "Not reported" is a category and counts in the denominator.
- The Total column has its N in 14.1.2, and no N in 14.1.1, where the rows have different denominators.
- The first footnote names the population, the last one says that the data are simulated. The texts are in `spec/tlf_shells.md`.

## 12. Sources

- Study protocol, CRF specification and mapping specification of SDTM-error-sim, commit `a498ecb`.
- CDISC. ADaM v2.1; ADaM Implementation Guide v1.3 (29 November 2021); ADaM Structure for Occurrence Data v1.1.
- CDISC ADaM Controlled Terminology, 2026-09-25. NCI Enterprise Vocabulary Services.
- FDA. *Allergic Rhinitis: Developing Drug Products for Treatment.* September 2018. https://www.fda.gov/media/71158/download
- FDA. *Adjusting for Covariates in Randomized Clinical Trials for Drugs and Biological Products.* May 2023.
  https://www.fda.gov/media/148910/download
- FDA. *Study Data Technical Conformance Guide.* October 2026. https://www.fda.gov/media/153632/download
- FDA. *Standard Safety Tables and Figures: Integrated Guide.* April 2025. https://www.fda.gov/media/187065/download
- ICH E3, *Structure and Content of Clinical Study Reports*; ICH E9, *Statistical Principles for Clinical Trials*.
- admiral 1.6.1, reference and vignettes.

## 13. Out of scope

Per-protocol population, notable vital sign values, age groups, listings, narratives, figures and Define-XML.
