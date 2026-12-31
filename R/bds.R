# Derivations shared by the BDS datasets (ADTNSS, ADVS and ADEX). Rules: docs/sap.md, sections 3.2 to 3.4.

# Planned visits and protocol windows, in study days (SAP 3.3)
analysis_visits <- data.frame(
  VISIT = c("SCREENING", "BASELINE", "WEEK 2", "WEEK 4", "EARLY TERMINATION"),
  AVISIT = c("Screening", "Baseline", "Week 2", "Week 4", "Early Termination"),
  AVISITN = c(1, 2, 3, 4, 90),
  first_day = c(-9, 1, 12, 26, 2),
  last_day = c(-5, 1, 18, 32, Inf)
)

read_parameters <- function(dataset, path = "spec/adam_parameters.csv") {
  parameters <- read.csv(path)
  parameters[parameters$dataset == dataset, c("PARAMCD", "PARAMN", "PARAM")]
}

# Adds PARAM and PARAMN, and keeps only the parameters of the specification
derive_parameters <- function(data, parameters) {
  data |>
    filter(PARAMCD %in% parameters$PARAMCD) |>
    derive_vars_merged(dataset_add = parameters, by_vars = exprs(PARAMCD), relationship = "many-to-one")
}

# ADT from the SDTM date, and ADY counted from TRTSDT, without Day 0 (SAP 3.2)
derive_analysis_day <- function(data, dtc) {
  data <- data |>
    derive_vars_dt(new_vars_prefix = "A", dtc = !!enexpr(dtc)) |>
    derive_vars_dy(reference_date = TRTSDT, source_vars = exprs(ADT))
  if (anyNA(data$ADY)) stop("Partial or missing visit date: ", paste(unique(data$USUBJID[is.na(data$ADY)]), collapse = ", "))
  data
}

# AVISIT and AVISITN from VISIT. No rule exists for a visit outside its window, so the program stops (SAP 3.3)
derive_analysis_visit <- function(data) {
  row <- match(data$VISIT, analysis_visits$VISIT)
  if (anyNA(row)) stop("Unknown visit: ", paste(unique(data$VISIT[is.na(row)]), collapse = ", "))

  outside <- data$ADY < analysis_visits$first_day[row] | data$ADY > analysis_visits$last_day[row]
  if (any(outside)) {
    stop("Visit outside its window: ", paste(unique(paste(data$USUBJID, data$VISIT)[outside]), collapse = ", "))
  }
  data$AVISIT <- analysis_visits$AVISIT[row]
  data$AVISITN <- analysis_visits$AVISITN[row]
  data
}

# Baseline is the value at V2. The flags --LOBXFL of the SDTM mark V1 and are not used (SAP 3.4)
derive_baseline <- function(data) {
  data |>
    mutate(ABLFL = if_else(VISITNUM == 2 & !is.na(AVAL), "Y", NA_character_)) |>
    derive_var_base(by_vars = exprs(USUBJID, PARAMCD), source_var = AVAL, new_var = BASE, filter = ABLFL == "Y") |>
    restrict_derivation(derivation = derive_var_chg, filter = AVISITN > 2)
}

# ASEQ: 1 to n within the subject
derive_sequence <- function(data, order) {
  derive_var_obs_number(data, by_vars = exprs(USUBJID), order = order, new_var = ASEQ, check_type = "error") |>
    arrange(USUBJID, ASEQ)
}
