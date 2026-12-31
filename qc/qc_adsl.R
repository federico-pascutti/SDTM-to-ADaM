# Study:   FICT-RHI-201 (fictional study, simulated data)
# Purpose: second, separate programming of ADSL from the SAP and the specification
# Input:   data/sdtm/{dm,ds,ex,ie,qs,vs}.xpt, spec/adam_spec.csv
# Result:  data frame qc_adsl (no file is written)
# Uses base R and haven only.

# Helpers ---------------------------------------------------------------------

read_domain <- function(name) {
  as.data.frame(haven::read_xpt(file.path("data", "sdtm", paste0(name, ".xpt"))))
}

# ISO 8601 text to Date. Blank gives NA; a partial or invalid date stops.
to_date <- function(x, what) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  out <- as.Date(rep(NA_character_, length(x)))
  filled <- x != ""
  full <- grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}(T.*)?$", x)
  if (any(filled & !full)) stop(what, ": date is not complete")
  out[filled] <- as.Date(substr(x[filled], 1, 10), format = "%Y-%m-%d")
  if (anyNA(out[filled])) stop(what, ": date is not valid")
  out
}

# Row of `data` for each subject in `ids`; NA when there is none.
one_row <- function(ids, data, what) {
  if (anyDuplicated(data$USUBJID)) stop(what, ": more than one record in a subject")
  match(ids, data$USUBJID)
}

# First or last date of each subject in `ids`; NA when there is none.
date_by_subject <- function(ids, usubjid, dates, fun) {
  days <- tapply(as.numeric(dates), usubjid, fun)
  as.Date(as.numeric(days[ids]), origin = "1970-01-01")
}

blank_if_na <- function(x) ifelse(is.na(x), "", as.character(x))

# Input -----------------------------------------------------------------------

dm <- read_domain("dm")
ds <- read_domain("ds")
ex <- read_domain("ex")
ie <- read_domain("ie")
qs <- read_domain("qs")
vs <- read_domain("vs")

spec <- read.csv(file.path("spec", "adam_spec.csv"), colClasses = "character")
spec <- spec[spec$dataset == "ADSL", ]
spec <- spec[order(as.integer(spec$order)), ]

# Subjects: one record per DM subject -------------------------------------------

if (anyDuplicated(dm$USUBJID)) stop("DM: more than one record in a subject")
dm <- dm[order(dm$USUBJID, method = "radix"), ]
ids <- as.character(dm$USUBJID)
for (domain in list(ds, ex, ie, qs, vs)) {
  if (!all(domain$USUBJID %in% ids)) {
    stop(domain$DOMAIN[1], ": subject not in DM")
  }
}

copied <- c("STUDYID", "USUBJID", "SUBJID", "SITEID", "COUNTRY", "AGE", "AGEU",
            "SEX", "RACE", "ETHNIC", "ARM", "ACTARM", "ARMNRS")
adsl <- dm[copied]
rownames(adsl) <- NULL
screen_fail <- adsl$ARMNRS == "SCREEN FAILURE"

# Reason for screen failure -----------------------------------------------------

ie_count <- as.integer(table(factor(ie$USUBJID, levels = ids)))
if (any(ie_count[screen_fail] != 1)) {
  stop("IE: a screen failure does not have exactly one record")
}
if (any(ie_count[!screen_fail] != 0)) {
  stop("IE: a subject who is not a screen failure has a record")
}
ie_row <- one_row(ids, ie, "IE")
adsl$SCRFREAS <- ifelse(screen_fail,
                        paste0(ie$IETESTCD[ie_row], ": ", ie$IETEST[ie_row]), "")

# Treatment ---------------------------------------------------------------------

arms <- c("FICT-001 10 mg", "PLACEBO")
if (!all(adsl$ARM %in% c(arms, "")) || !all(adsl$ACTARM %in% c(arms, ""))) {
  stop("DM: arm not in the specification")
}
if (any((adsl$ARM == "") != screen_fail) || any((adsl$ACTARM == "") != screen_fail)) {
  stop("DM: arm is not blank for screen failures only")
}
adsl$TRT01P <- adsl$ARM
adsl$TRT01PN <- as.numeric(match(adsl$TRT01P, arms))
adsl$TRT01A <- adsl$ACTARM
adsl$TRT01AN <- as.numeric(match(adsl$TRT01A, arms))

# Populations -------------------------------------------------------------------

random <- ds[ds$DSCAT == "PROTOCOL MILESTONE" & ds$DSDECOD == "RANDOMIZED", ]
random_row <- one_row(ids, random, "DS randomization")
adsl$FASFL <- ifelse(is.na(random_row), "N", "Y")

# Double-blind doses only: the run-in does not count, a placebo tablet does.
dose <- ex[ex$EPOCH == "TREATMENT", ]
adsl$SAFFL <- ifelse(ids %in% dose$USUBJID[dose$EXSTDTC != ""], "Y", "N")

# Dates -------------------------------------------------------------------------

adsl$RFICDT <- to_date(dm$RFICDTC, "DM.RFICDTC")
adsl$RANDDT <- to_date(random$DSSTDTC, "DS.DSSTDTC")[random_row]

dose_start <- to_date(dose$EXSTDTC, "EX.EXSTDTC")
dose_end <- to_date(dose$EXENDTC, "EX.EXENDTC")
if (anyNA(dose_start) || anyNA(dose_end)) stop("EX: double-blind dose without a date")
adsl$TRTSDT <- date_by_subject(ids, dose$USUBJID, dose_start, min)
adsl$TRTEDT <- date_by_subject(ids, dose$USUBJID, dose_end, max)

# TRTSDT and DM.RFSTDTC must be the same date, or both missing.
rfstdt <- to_date(dm$RFSTDTC, "DM.RFSTDTC")
if (any(is.na(adsl$TRTSDT) != is.na(rfstdt)) || any(adsl$TRTSDT != rfstdt, na.rm = TRUE)) {
  stop("TRTSDT is not equal to DM.RFSTDTC in every subject")
}
adsl$TRTDURD <- as.numeric(adsl$TRTEDT - adsl$TRTSDT) + 1

# End of study ------------------------------------------------------------------

final <- ds[ds$DSCAT == "DISPOSITION EVENT", ]
final_row <- one_row(ids, final, "DS disposition event")
if (anyNA(final_row)) stop("DS: subject without a disposition event")
final_term <- as.character(final$DSDECOD)[final_row]
if (any(final_term == "")) stop("DS: disposition event without a term")
if (any((final_term == "SCREEN FAILURE") != screen_fail)) {
  stop("DS and DM do not agree on the screen failures")
}
adsl$EOSSTT <- ifelse(final_term == "COMPLETED", "COMPLETED",
                      ifelse(final_term == "SCREEN FAILURE", "", "DISCONTINUED"))
adsl$EOSDT <- to_date(final$DSSTDTC, "DS.DSSTDTC")[final_row]
adsl$EOSDT[adsl$EOSSTT == ""] <- NA
adsl$DCSREAS <- ifelse(adsl$EOSSTT == "DISCONTINUED", final_term, "")

# Baseline values ---------------------------------------------------------------

# Height and weight are measured at V1 only.
height <- vs[vs$VSTESTCD == "HEIGHT" & vs$VISITNUM == 1, ]
weight <- vs[vs$VSTESTCD == "WEIGHT" & vs$VISITNUM == 1, ]
if (any(height$VSSTRESU != "cm") || any(weight$VSSTRESU != "kg")) {
  stop("VS: height is not in cm or weight is not in kg")
}
adsl$HEIGHTBL <- as.numeric(height$VSSTRESN)[one_row(ids, height, "VS height")]
adsl$WEIGHTBL <- as.numeric(weight$VSSTRESN)[one_row(ids, weight, "VS weight")]
adsl$BMIBL <- adsl$WEIGHTBL / (adsl$HEIGHTBL / 100)^2

# Baseline TNSS is the total score at V2, for the full analysis set.
tnss <- qs[qs$QSTESTCD == "TNSSTOT" & qs$VISITNUM == 2, ]
adsl$TNSSBL <- as.numeric(tnss$QSSTRESN)[one_row(ids, tnss, "QS total score")]
adsl$TNSSBL[adsl$FASFL != "Y"] <- NA

# Variables, order and attributes of the specification ----------------------------

if (!setequal(names(adsl), spec$variable)) stop("Variables differ from the specification")
qc_adsl <- adsl[spec$variable]
for (i in seq_len(nrow(spec))) {
  name <- spec$variable[i]
  value <- qc_adsl[[name]]
  is_date <- inherits(value, "Date")
  if (is_date != (spec$format[i] != "")) stop(name, ": date and format do not agree")
  if (is_date) {
    value <- as.Date(as.numeric(value), origin = "1970-01-01")
    attr(value, "format.sas") <- sub("\\.$", "", spec$format[i])
  } else if (spec$type[i] == "Char") {
    value <- blank_if_na(value)
    if (any(nchar(value, type = "bytes") > as.integer(spec$length[i]))) {
      stop(name, ": text is longer than the specification")
    }
  } else {
    value <- as.numeric(value)
  }
  attr(value, "label") <- spec$label[i]
  qc_adsl[[name]] <- value
}
