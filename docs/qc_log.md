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

## Readings of the specification

Points that the second programmer reported as not explicit. Both programs read them in the same way, except
where noted, and none changes a value in these data.

| Point | Reading |
|---|---|
| `HEIGHTBL`, `WEIGHTBL`, `BMIBL` in screen failures | Filled, because the specification does not exclude them. Tables use the full analysis set, so these values are not shown |
| `RANDDT`: the row names `DSDECOD` = RANDOMIZED only | `DSCAT` = PROTOCOL MILESTONE is also required, as for `FASFL` |
| `SCRFREAS`: SAP 5.1 stops at more than one criterion; the specification also stops at none, or at a record of another subject | The stricter rule of the specification |
| Partial or missing double-blind dose dates, also for `SAFFL` | Not covered when the second program was written; now in SAP 3.6. Both programs stop; there are none |
| `EOSSTT`: "any other value" gives DISCONTINUED, which would include a blank term | Both programs stop at a blank term in a randomized subject. In a screen failure only the second stops; the first leaves `EOSSTT` blank. There are none |
| Visit windows (SAP 3.3) | A rule for the datasets with visits; not checked in ADSL |
| A randomized subject without a disposition event | Not covered when the second program was written; now in SAP 3.6. Both programs stop; there are none |

## Review

Reviewed by the study owner: pending.
