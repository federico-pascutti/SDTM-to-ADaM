# QC log: double programming of ADSL

| | |
|---|---|
| Date | 2026-12-31 |
| First program | `R/adsl.R` (admiral), output `data/adam/adsl.xpt` |
| Second program | `qc/qc_adsl.R` (base R and haven only) |
| Comparison | `qc/compare_adsl.R`, diffdf 1.1.2, key `USUBJID`; report in `qc/adsl_diffdf.txt` |
| Criterion | Zero differences in records, variables, order, types, values (numbers: absolute tolerance 1e-10), labels and date formats |
| Result | **Zero differences: 64 records, 32 variables** |

## Method and its limit

The second program was written in a separate session, in a folder that held only `docs/sap.md`, `spec/`, `data/sdtm/`, and haven with its
dependencies. It was finished before the first comparison, and it was not changed after it.

**This is a separate second programming, not the work of a second person.** Both programs follow the same SAP and specification, so the
comparison finds programming errors. It does not find an error in the SAP or the specification.

Stored variable lengths are not part of the comparison, because the second program makes a data frame, not a file. They are checked
against the specification in `tests/testthat/test-adam-structure.R`.

The dataset label was added to the specification after the second program was written. It is not part of the comparison, and is checked in
the same test.

## Comparisons

| Run | Result | Cause | Action |
|---|---|---|---|
| 1 | No difference in records, variables, types, values or labels. The attribute `format.sas` differed in 5 variables: `RFICDT`, `RANDDT`, `TRTSDT`, `TRTEDT`, `EOSDT` | The comparison program. The XPT file has the format of the specification (`DATE9.`), but haven returns it inside the attribute `haven_meta`, which the comparison removed | `qc/compare_adsl.R` now takes the format from `haven_meta`. Neither ADSL program was changed |
| 2 | Zero differences | | |
| 3 | Zero differences | Repeated after the review of the readings below | The specification is more explicit, and `R/adsl.R` has one more check. `qc/qc_adsl.R` was not changed |

## Readings of the specification

Points that the second programmer reported as not explicit, and what was done with each one. None changes a value in these data.

| Point | Reading | What was done |
|---|---|---|
| `HEIGHTBL`, `WEIGHTBL`, `BMIBL` in screen failures | Both programs fill them. Tables use the full analysis set, so these values are not shown | The specification now says that they are filled for every subject with a value at V1, screen failures included |
| `RANDDT`: the row named `DSDECOD` = RANDOMIZED only | Both programs also require `DSCAT` = PROTOCOL MILESTONE, as for `FASFL` | The specification now asks for it |
| `SCRFREAS`: SAP 5.1 stops at more than one criterion; the specification also stops at none, or at a record of another subject | Both programs follow the stricter rule of the specification | The stricter rule is now in SAP 3.6 |
| Partial or missing double-blind dose dates, also for `SAFFL` | Both programs stop; there are none | Added to SAP 3.6 |
| `EOSSTT`: "any other value" gives DISCONTINUED, which would include a blank term | Both programs stopped at a blank term in a randomized subject, but only the second in a screen failure. There are none | `R/adsl.R` now stops in both cases, with a test. Added to SAP 3.6 |
| Visit windows (SAP 3.3) | A rule for the datasets with visits; neither program checks it in ADSL | No change: ADTNSS and ADVS check it |
| A randomized subject without a disposition event | Both programs stop; there are none | Added to SAP 3.6 |

## Review

Reviewed by the study owner: Federico Pascutti, 2026-12-31. Report and readings checked, unclear points were added to the specification.
