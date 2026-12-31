# ADVS: blood pressure, pulse and temperature by visit. Rules: spec/adam_spec.csv and docs/sap.md, sections 3 and 8.4.
# Run from the root of the repository, after R/adsl.R: Rscript R/advs.R

library(dplyr, warn.conflicts = FALSE)
library(admiral, warn.conflicts = FALSE)

make_advs <- function(vs, adsl, parameters) {
  subjects <- adsl |>
    convert_blanks_to_na() |>
    filter(SAFFL == "Y") |>
    select(STUDYID, USUBJID, SITEID, AGE, SEX, RACE, SAFFL, TRTA = TRT01A, TRTAN = TRT01AN, TRTSDT)

  vs |>
    convert_blanks_to_na() |>
    select(USUBJID, PARAMCD = VSTESTCD, VISITNUM, VISIT, VSDTC, AVAL = VSSTRESN, SRCSEQ = VSSEQ) |>
    inner_join(subjects, by = "USUBJID", relationship = "many-to-one") |>
    derive_parameters(parameters) |>
    derive_analysis_day(VSDTC) |>
    derive_analysis_visit() |>
    derive_baseline() |>
    mutate(
      ANL01FL = if_else(AVISITN %in% 2:4 & !is.na(AVAL), "Y", NA_character_),
      SRCDOM = "VS",
      SRCVAR = "VSSTRESN"
    ) |>
    derive_sequence(exprs(PARAMN, AVISITN))
}

if (sys.nframe() == 0L) {
  for (file in c("read_sdtm", "read_adam", "write_adam", "bds")) source(file.path("R", paste0(file, ".R")))
  advs <- make_advs(read_sdtm("VS"), read_adam("ADSL"), read_parameters("ADVS"))
  write_adam(advs, "ADVS")
}
