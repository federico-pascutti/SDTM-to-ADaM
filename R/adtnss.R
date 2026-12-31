# ADTNSS: TNSS items and total score by visit. Rules: spec/adam_spec.csv and docs/sap.md, sections 3, 4 and 7.
# Run from the root of the repository, after R/adsl.R: Rscript R/adtnss.R

library(dplyr, warn.conflicts = FALSE)
library(admiral, warn.conflicts = FALSE)

# No total score at a visit where any of the 4 items is missing (SAP 7.2)
drop_incomplete_totals <- function(data) {
  data |>
    group_by(USUBJID, VISITNUM) |>
    filter(PARAMCD != "TNSSTOT" | n_distinct(PARAMCD[PARAMCD != "TNSSTOT" & !is.na(AVAL)]) == 4) |>
    ungroup()
}

# Sensitivity analysis: a subject without Week 4 gets a copy of the Early Termination record as Week 4 (SAP 7.3)
add_locf_records <- function(data, subjects, parameters) {
  no_week_4 <- data |>
    group_by(USUBJID, PARAMCD) |>
    filter(!any(AVISITN == 4)) |>
    ungroup()
  locf <- no_week_4 |>
    filter(AVISITN == 90) |>
    mutate(AVISIT = "Week 4", AVISITN = 4, DTYPE = "LOCF")

  # Every subject needs one of the two records for every parameter
  week_4 <- bind_rows(filter(data, AVISITN == 4), locf)
  without <- expand.grid(PARAMCD = parameters$PARAMCD, USUBJID = subjects$USUBJID, stringsAsFactors = FALSE) |>
    anti_join(week_4, by = c("USUBJID", "PARAMCD"))
  if (nrow(without) > 0) {
    stop("No Week 4 and no Early Termination record: ", paste(without$USUBJID, without$PARAMCD, collapse = ", "))
  }
  bind_rows(mutate(data, DTYPE = NA_character_), locf)
}

make_adtnss <- function(qs, adsl, parameters) {
  subjects <- adsl |>
    convert_blanks_to_na() |>
    filter(FASFL == "Y") |>
    select(STUDYID, USUBJID, SITEID, AGE, SEX, RACE, FASFL, TRTP = TRT01P, TRTPN = TRT01PN, TRTSDT)

  qs |>
    convert_blanks_to_na() |>
    select(USUBJID, PARAMCD = QSTESTCD, VISITNUM, VISIT, QSDTC, AVAL = QSSTRESN, SRCSEQ = QSSEQ) |>
    inner_join(subjects, by = "USUBJID", relationship = "many-to-one") |>
    derive_parameters(parameters) |>
    drop_incomplete_totals() |>
    derive_analysis_day(QSDTC) |>
    derive_analysis_visit() |>
    derive_baseline() |>
    add_locf_records(subjects, parameters) |>
    mutate(
      ANL01FL = if_else(AVISITN %in% 2:4 & !is.na(AVAL) & is.na(DTYPE), "Y", NA_character_),
      ANL02FL = if_else(AVISITN == 4 & !is.na(AVAL), "Y", NA_character_),
      SRCDOM = "QS",
      SRCVAR = "QSSTRESN"
    ) |>
    derive_sequence(exprs(PARAMN, AVISITN, DTYPE))
}

if (sys.nframe() == 0L) {
  for (file in c("read_sdtm", "read_adam", "write_adam", "bds")) source(file.path("R", paste0(file, ".R")))
  adtnss <- make_adtnss(read_sdtm("QS"), read_adam("ADSL"), read_parameters("ADTNSS"))
  write_adam(adtnss, "ADTNSS")
}
