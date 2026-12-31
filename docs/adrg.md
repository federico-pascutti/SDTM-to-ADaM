# Analysis data reviewer's guide (short version)

Study FICT-RHI-201. The study is fictional and all data are simulated. This guide borrows the purpose of an ADRG, not its full template.
The complete rules, with their sources, are in the [statistical analysis plan](sap.md) (SAP).

## Study

Randomized, double-blind trial of FICT-001 10 mg against placebo in seasonal allergic rhinitis. 64 subjects were screened and 60 were
randomized, 30 to each arm. A placebo run-in comes before randomization. The endpoint is the change from baseline in the Total Nasal
Symptom Score (TNSS) at Week 4.

## Input

The clean SDTM datasets of [SDTM-error-sim](https://github.com/federico-pascutti/SDTM-error-sim), at commit `a498ecb`. A frozen copy is in
`data/sdtm/`, and [provenance.md](provenance.md) shows how it was checked.

## Datasets

| Dataset | Content | Structure | Records | Made from | Program |
|---|---|---|---|---|---|
| ADSL | Subjects: treatment, dates, populations, disposition, baseline values | One per screened subject | 64 | SDTM DM, EX, DS, IE, VS, QS | `R/adsl.R` |
| ADTNSS | TNSS: four symptoms and total | BDS | 1205 | SDTM QS; ADSL | `R/adtnss.R` |
| ADVS | Vital signs | BDS | 956 | SDTM VS; ADSL | `R/advs.R` |
| ADAE | Adverse events | OCCDS | 89 | SDTM AE; ADSL | `R/adae.R` |
| ADEX | Treatment duration, tablets taken, compliance | BDS | 180 | SDTM DA; ADSL | `R/adex.R` |

ADSL is made first, because the others read it. `R/adae.R` also reads SDTM DM, only to check the reference date. Variables and their
derivations are in [spec/adam_spec.csv](../spec/adam_spec.csv). There is no Define-XML.

Every table is made from ADaM datasets only; none reads SDTM.

## Main decisions

| Topic | Decision | SAP |
|---|---|---|
| Status of the analysis | The method was chosen after the data had been seen | [1](sap.md#1-status-of-this-plan) |
| Reference date | Study days count from the first double-blind dose (`TRTSDT`). The run-in does not count, and there is no Day 0 | [3.2](sap.md#32-reference-date-and-study-days) |
| Baseline | Value at V2, not the SDTM flag `QSLOBXFL` or `VSLOBXFL`, which marks V1 | [3.4](sap.md#34-baseline) |
| Data checks | The programs stop when the data have a case without a rule | [3.6](sap.md#36-data-checks-that-stop-the-program) |
| Populations | Full analysis set: all randomized subjects. Safety: at least one double-blind dose. Both hold the same 60 subjects | [4](sap.md#4-analysis-populations) |
| Primary analysis | ANCOVA of the change at Week 4 with treatment, baseline TNSS and site; observed values only (58 subjects). Flag `ANL01FL` | [7.1](sap.md#71-primary-analysis) |
| Sensitivity analysis | The early termination value is used for the 2 subjects without Week 4 (`DTYPE` = "LOCF"). Flag `ANL02FL` | [7.3](sap.md#73-sensitivity-analysis-subjects-without-week-4) |
| Treatment-emergent | Starts on or after Day 1, with no end limit. Worsening of an earlier event is not counted | [8.1](sap.md#81-treatment-emergent-adverse-events) |
| Partial dates | Two adverse events have no start day. The first day of the month is used, with `ASTDTF` = "D". It does not change the treatment-emergent flag | [8.2](sap.md#82-partial-start-dates) |

## Checks

- ADSL was programmed twice; the comparison has no differences: [qc_log.md](qc_log.md).
- Conformance checks and their limits: [adam_conformance.md](adam_conformance.md). They are not an official validation.
