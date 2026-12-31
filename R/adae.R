# ADAE: one record per adverse event. Rules: spec/adam_spec.csv and docs/sap.md, sections 3.2 and 8.
# Run from the root of the repository, after R/adsl.R: Rscript R/adae.R

library(dplyr, warn.conflicts = FALSE)
library(admiral, warn.conflicts = FALSE)

# Only the day of a start date is imputed, and only when the month is after the month of Day 1, so the imputation cannot
# decide whether the event is treatment-emergent. No rule exists for the other cases (SAP 8.2)
check_adverse_event_dates <- function(ae) {
  complete <- "^[0-9]{4}-[0-9]{2}-[0-9]{2}"
  start <- coalesce(ae$AESTDTC, "")
  no_day <- grepl("^[0-9]{4}-[0-9]{2}$", start)
  event <- paste(ae$USUBJID, ae$AESEQ)

  no_month <- !grepl(complete, start) & !no_day
  if (any(no_month)) stop("Start date without a month: ", paste(event[no_month], collapse = ", "))

  too_early <- no_day & substr(start, 1, 7) <= format(ae$TRTSDT, "%Y-%m")
  if (any(too_early)) stop("Partial start date not after the month of Day 1: ", paste(event[too_early], collapse = ", "))

  partial_end <- !is.na(ae$AEENDTC) & !grepl(complete, ae$AEENDTC)
  if (any(partial_end)) stop("Partial end date: ", paste(event[partial_end], collapse = ", "))
  invisible(TRUE)
}

severity_number <- function(severity) {
  number <- unname(c(MILD = 1, MODERATE = 2, SEVERE = 3)[severity])
  if (anyNA(number)) stop("Missing or unknown severity")
  number
}

make_adae <- function(ae, adsl, dm) {
  # Day 1 of the protocol and TRTSDT must be the same date (SAP 3.2)
  check_reference_date(adsl, dm)

  unknown <- setdiff(ae$USUBJID, adsl$USUBJID)
  if (length(unknown) > 0) stop("Adverse event of a subject who is not in ADSL: ", paste(unknown, collapse = ", "))

  subjects <- adsl |>
    convert_blanks_to_na() |>
    filter(SAFFL == "Y") |>
    select(USUBJID, SITEID, AGE, SEX, RACE, SAFFL, TRTA = TRT01A, TRTAN = TRT01AN, TRTSDT, TRTEDT)

  events <- ae |>
    convert_blanks_to_na() |>
    inner_join(subjects, by = "USUBJID", relationship = "many-to-one")
  check_adverse_event_dates(events)

  events |>
    derive_vars_dt(
      new_vars_prefix = "AST", dtc = AESTDTC,
      highest_imputation = "D", date_imputation = "first", flag_imputation = "date"
    ) |>
    derive_vars_dt(new_vars_prefix = "AEN", dtc = AEENDTC) |>
    derive_vars_dy(reference_date = TRTSDT, source_vars = exprs(ASTDT, AENDT)) |>
    mutate(
      # Literal rule of the protocol: starts on or after Day 1, with no end limit (SAP 8.1)
      TRTEMFL = if_else(ASTDT >= TRTSDT, "Y", NA_character_),
      ASEV = AESEV,
      ASEVN = severity_number(ASEV)
    ) |>
    arrange(USUBJID, AESEQ)
}

if (sys.nframe() == 0L) {
  for (file in c("read_sdtm", "read_adam", "check_reference_date", "write_adam")) source(file.path("R", paste0(file, ".R")))
  write_adam(make_adae(read_sdtm("AE"), read_adam("ADSL"), read_sdtm("DM")), "ADAE")
}
