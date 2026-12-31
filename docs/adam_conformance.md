# ADaM conformance checks

**This is not an official validation.** The checks below were chosen and programmed for this project. They are not the CDISC ADaM
conformance rules, and a "pass" here says nothing about those rules.

## Why there is no CORE report

CDISC CORE 1.0.0, the engine used in SDTM-error-sim, has no ADaM rules. It accepts ADaM as a standard, but its `list-rules` command returned
an empty list for `adamig` 1-0, 1-1, 1-2 and 1-3, and for the `adam` part of `tig` 1-0 (checked on 2026-12-31). As a control, `sdtmig` 3-4
returned 562 rules. A CORE run on these datasets would check nothing, and its empty report would look like a pass. CDISC also
publishes the ADaM conformance rules as a document (version 5.0). They were not applied here.

## Checks against the specification

`qc/check_conformance.R` reads the files of `data/adam/` and compares them with `spec/adam_spec.csv` and `spec/adam_datasets.csv`.
Result: 7 checks on 5 datasets, no finding ([qc/adam_conformance.csv](../qc/adam_conformance.csv)).

| Check | Made with |
|---|---|
| Limits of XPT version 5 for names, labels, formats and text length | xportr 0.6.1, `xpt_validate()` |
| Same variables as the specification, in the same order | `xportr_order()` |
| Types | `xportr_type()` |
| Variable labels | `xportr_label()` |
| Dataset label | `xportr_df_label()` |
| Stored lengths, date formats | Own comparison: xportr sets them when it writes a file, but does not check them in a file |

`tests/testthat/test-conformance.R` changes a dataset in memory and confirms that each check then fails.
`tests/testthat/test-adam-structure.R` makes the same comparison without xportr, and also checks the number of records and the keys.

## Tests that cite the ADaM Implementation Guide

`tests/testthat/test-adamig.R` tests rules of the ADaM Implementation Guide 1.3 (ADaMIG) and of the ADaM structure for occurrence
data 1.1 (OCCDS). Most rules come from the entry of a variable in the variable tables of those documents. One record per subject is
part of the structure of ADSL. Some tests are stricter than the text: `AVISIT` and `AVISITN` are one-to-one in the whole dataset, not only
within a parameter, and `PARAMN`, which is optional, is filled on every record. All pass.

| Source | Variables | Rule |
|---|---|---|
| ADaMIG, ADSL | `STUDYID`, `USUBJID`, `SUBJID`, `SITEID`, `AGE`, `AGEU`, `SEX`, `RACE`, `ARM`, `TRT01P` | Required variables; one record per subject |
| ADaMIG, ADSL | `TRTSDT`, `TRTEDT`, `RANDDT` | Present, because there is a study drug and randomization |
| ADaMIG, ADSL | `FASFL`, `SAFFL` | At least one population flag, never blank |
| ADaMIG, ADSL | `DCSREAS` | Blank for subjects who completed the study |
| ADaMIG, ADSL and BDS | `TRT01PN`, `TRT01AN`, `TRTPN`, `TRTAN` | One-to-one with the text variable; both filled or both blank |
| ADaMIG, BDS | `TRTP`, `TRTA` | Match a treatment of the subject in ADSL |
| ADaMIG, BDS | `PARAM`, `PARAMCD`, `PARAMN` | Filled on every record; valid names; one-to-one |
| ADaMIG, BDS | `AVISIT`, `AVISITN` | One-to-one |
| ADaMIG, BDS | `ABLFL`, `BASE` | One baseline record per subject and parameter; `BASE` is its `AVAL` |
| ADaMIG, BDS | `CHG` | `AVAL` - `BASE` on every record after baseline, analyzed or not |
| ADaMIG, BDS | `DTYPE` | Filled on the imputed records, and only there |
| ADaMIG, BDS | `ASEQ` | Unique in each subject |
| ADaMIG, BDS | `SRCDOM`, `SRCVAR`, `SRCSEQ` | Lead to the SDTM record that holds the value |
| ADaMIG, BDS and OCCDS | `ADY`, `ASTDY`, `AENDY` | Days from the anchor date, which is `TRTSDT` in this study |
| ADaMIG and OCCDS | `ASTDTF` | Filled when the start date was imputed, and only then |
| OCCDS, adverse events | Required variables, `AESEQ`, `ASEVN` | Present; `AESEQ` is that of SDTM; a low severity has a low number |

## Not checked

- The rest of the ADaMIG, and the CDISC ADaM conformance rules.
- Controlled terminology, except by reading: the values were chosen from the ADaM terminology of 2026-09-25, but no program compares them.
- Define-XML: there is none.
