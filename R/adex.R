# ADEX: duration, tablets taken and compliance in the double-blind period. Rules: spec/adam_spec.csv and docs/sap.md, section 6.
# Run from the root of the repository, after R/adsl.R: Rscript R/adex.R

library(dplyr, warn.conflicts = FALSE)
library(admiral, warn.conflicts = FALSE)

tablets_per_day <- 1

# Tablets taken: dispensed minus returned, over the bottles dispensed at V2 and V3. The run-in bottle was dispensed at V1
count_tablets <- function(da, subjects) {
  bottle <- paste(da$USUBJID, da$DAREFID)
  not_dispensed <- setdiff(bottle[da$DATESTCD == "RETAMT"], bottle[da$DATESTCD == "DISPAMT"])
  if (length(not_dispensed) > 0) stop("Bottle returned but not dispensed: ", paste(not_dispensed, collapse = ", "))

  dispensed <- da |>
    filter(DATESTCD == "DISPAMT", VISITNUM %in% c(2, 3)) |>
    select(USUBJID, DAREFID, dispensed = DASTRESN)
  returned <- da |>
    filter(DATESTCD == "RETAMT") |>
    select(USUBJID, DAREFID, returned = DASTRESN)
  bottles <- dispensed |>
    filter(USUBJID %in% subjects) |>
    left_join(returned, by = c("USUBJID", "DAREFID"), relationship = "one-to-one")

  no_count <- is.na(bottles$dispensed) | is.na(bottles$returned)
  if (any(no_count)) {
    stop("Double-blind bottle without a count: ", paste(bottles$USUBJID[no_count], bottles$DAREFID[no_count], collapse = ", "))
  }
  without <- setdiff(subjects, bottles$USUBJID)
  if (length(without) > 0) stop("No double-blind bottle: ", paste(without, collapse = ", "))

  bottles |>
    group_by(USUBJID) |>
    summarise(TABTAKEN = sum(dispensed) - sum(returned))
}

make_adex <- function(da, adsl, parameters) {
  subjects <- adsl |>
    convert_blanks_to_na() |>
    filter(SAFFL == "Y")
  tablets <- count_tablets(convert_blanks_to_na(da), subjects$USUBJID)

  values <- subjects |>
    inner_join(tablets, by = "USUBJID", relationship = "one-to-one") |>
    mutate(
      TRTDUR = TRTDURD,
      COMPL = 100 * TABTAKEN / (TRTDUR * tablets_per_day)
    )
  one_parameter <- function(code) mutate(values, PARAMCD = code, AVAL = .data[[code]])

  bind_rows(lapply(parameters$PARAMCD, one_parameter)) |>
    select(
      STUDYID, USUBJID, SITEID, AGE, SEX, RACE, SAFFL, TRTA = TRT01A, TRTAN = TRT01AN, TRTSDT, TRTEDT, PARAMCD, AVAL
    ) |>
    derive_parameters(parameters) |>
    derive_sequence(exprs(PARAMN))
}

if (sys.nframe() == 0L) {
  for (file in c("read_sdtm", "read_adam", "write_adam", "bds")) source(file.path("R", paste0(file, ".R")))
  write_adam(make_adex(read_sdtm("DA"), read_adam("ADSL"), read_parameters("ADEX")), "ADEX")
}
