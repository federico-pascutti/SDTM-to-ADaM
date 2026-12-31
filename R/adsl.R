# ADSL: one record per screened subject. Rules: spec/adam_spec.csv and docs/sap.md, sections 3 to 5.
# Run from the root of the repository: Rscript R/adsl.R

library(dplyr, warn.conflicts = FALSE)
library(admiral, warn.conflicts = FALSE)

# Reason for screen failure: exactly one IE record per screen failure, and none for other subjects (SAP 5.1)
derive_scrfreas <- function(adsl, ie) {
  failures <- adsl$USUBJID[adsl$ARMNRS %in% "SCREEN FAILURE"]
  if (anyDuplicated(ie$USUBJID) || !setequal(ie$USUBJID, failures)) {
    stop("IE must have exactly one record for each screen failure and none for other subjects")
  }
  derive_vars_merged(
    adsl,
    dataset_add = ie,
    by_vars = exprs(USUBJID),
    new_vars = exprs(SCRFREAS = paste0(IETESTCD, ": ", IETEST)),
    relationship = "one-to-one"
  )
}

arm_number <- function(arm) {
  number <- unname(c("FICT-001 10 mg" = 1, "PLACEBO" = 2)[arm])
  if (any(is.na(number) & !is.na(arm))) stop("Unknown arm: ", paste(unique(arm[is.na(number) & !is.na(arm)]), collapse = ", "))
  number
}

# No rule exists for these cases, so the program stops instead of leaving a silent gap
check_adsl_input <- function(double_blind, randomized, disposition) {
  incomplete <- is.na(double_blind$EXSTDT) | is.na(double_blind$EXENDT)
  if (any(incomplete)) {
    stop("Partial or missing double-blind dose date: ", paste(unique(double_blind$USUBJID[incomplete]), collapse = ", "))
  }
  if (!setequal(randomized$USUBJID, disposition$USUBJID)) {
    stop("Every randomized subject, and no other, must have a disposition event other than SCREEN FAILURE")
  }
}

make_adsl <- function(dm, ex, ds, ie, vs, qs) {
  dm <- convert_blanks_to_na(dm)
  # The placebo run-in is not study treatment: only double-blind doses count (SAP 3.2)
  double_blind <- ex |>
    convert_blanks_to_na() |>
    filter(EPOCH == "TREATMENT") |>
    derive_vars_dt(new_vars_prefix = "EXST", dtc = EXSTDTC) |>
    derive_vars_dt(new_vars_prefix = "EXEN", dtc = EXENDTC)
  ds <- ds |>
    convert_blanks_to_na() |>
    derive_vars_dt(new_vars_prefix = "DSST", dtc = DSSTDTC)
  randomized <- filter(ds, DSCAT == "PROTOCOL MILESTONE", DSDECOD == "RANDOMIZED")
  events <- filter(ds, DSCAT == "DISPOSITION EVENT")
  # Checked in all subjects, before the filter on the term: it would drop a blank one without an error
  if (anyNA(events$DSDECOD)) {
    stop("Disposition event without a term: ", paste(events$USUBJID[is.na(events$DSDECOD)], collapse = ", "))
  }
  disposition <- filter(events, DSDECOD != "SCREEN FAILURE")
  check_adsl_input(double_blind, randomized, disposition)

  adsl <- dm |>
    derive_scrfreas(convert_blanks_to_na(ie)) |>
    mutate(
      TRT01P = ARM, TRT01PN = arm_number(ARM),
      TRT01A = ACTARM, TRT01AN = arm_number(ACTARM)
    ) |>
    derive_var_merged_exist_flag(
      dataset_add = randomized, by_vars = exprs(USUBJID), new_var = FASFL,
      condition = TRUE, false_value = "N", missing_value = "N"
    ) |>
    derive_var_merged_exist_flag(
      dataset_add = double_blind, by_vars = exprs(USUBJID), new_var = SAFFL,
      condition = !is.na(EXSTDT), false_value = "N", missing_value = "N"
    ) |>
    derive_vars_dt(new_vars_prefix = "RFIC", dtc = RFICDTC) |>
    derive_vars_merged(
      dataset_add = randomized, by_vars = exprs(USUBJID),
      new_vars = exprs(RANDDT = DSSTDT), relationship = "one-to-one"
    ) |>
    derive_vars_merged(
      dataset_add = double_blind, by_vars = exprs(USUBJID),
      order = exprs(EXSTDT, EXSEQ), mode = "first", new_vars = exprs(TRTSDT = EXSTDT)
    ) |>
    derive_vars_merged(
      dataset_add = double_blind, by_vars = exprs(USUBJID),
      order = exprs(EXENDT, EXSEQ), mode = "last", new_vars = exprs(TRTEDT = EXENDT)
    ) |>
    derive_var_trtdurd() |>
    # Disposition of randomized subjects; screen failures stay blank (SAP 5.1)
    derive_vars_merged(
      dataset_add = disposition, by_vars = exprs(USUBJID),
      new_vars = exprs(
        EOSSTT = if_else(DSDECOD == "COMPLETED", "COMPLETED", "DISCONTINUED"),
        EOSDT = DSSTDT,
        DCSREAS = if_else(DSDECOD == "COMPLETED", NA_character_, DSDECOD)
      ),
      relationship = "one-to-one"
    ) |>
    # Height and weight are measured at V1 only (SAP 3.4)
    derive_vars_merged(
      dataset_add = vs, by_vars = exprs(USUBJID), filter_add = VSTESTCD == "HEIGHT" & VISITNUM == 1,
      new_vars = exprs(HEIGHTBL = VSSTRESN), relationship = "one-to-one"
    ) |>
    derive_vars_merged(
      dataset_add = vs, by_vars = exprs(USUBJID), filter_add = VSTESTCD == "WEIGHT" & VISITNUM == 1,
      new_vars = exprs(WEIGHTBL = VSSTRESN), relationship = "one-to-one"
    ) |>
    mutate(BMIBL = compute_bmi(height = HEIGHTBL, weight = WEIGHTBL)) |>
    derive_vars_merged(
      dataset_add = qs, by_vars = exprs(USUBJID), filter_add = QSTESTCD == "TNSSTOT" & VISITNUM == 2,
      new_vars = exprs(TNSSBL = QSSTRESN), relationship = "one-to-one"
    ) |>
    mutate(TNSSBL = if_else(FASFL == "Y", TNSSBL, NA_real_)) |>
    arrange(USUBJID)

  check_reference_date(adsl, dm)
  adsl
}

if (sys.nframe() == 0L) {
  for (file in c("read_sdtm", "check_reference_date", "write_adam")) source(file.path("R", paste0(file, ".R")))
  adsl <- make_adsl(
    dm = read_sdtm("DM"), ex = read_sdtm("EX"), ds = read_sdtm("DS"),
    ie = read_sdtm("IE"), vs = read_sdtm("VS"), qs = read_sdtm("QS")
  )
  write_adam(adsl, "ADSL")
}
