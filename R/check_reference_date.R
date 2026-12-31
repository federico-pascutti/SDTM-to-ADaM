# TRTSDT is the reference date of every study day in ADaM, and TRTEMFL uses Day 1 of the protocol (SAP 3.2).
# Stops if ADSL.TRTSDT and DM.RFSTDTC differ in any subject, or if only one of them is missing.

check_reference_date <- function(adsl, dm) {
  if (anyDuplicated(adsl$USUBJID) || anyDuplicated(dm$USUBJID) || !setequal(adsl$USUBJID, dm$USUBJID)) {
    stop("ADSL and DM do not have the same subjects, once each")
  }
  first_dose <- format(adsl$TRTSDT, "%Y-%m-%d")
  day_1 <- dm$RFSTDTC[match(adsl$USUBJID, dm$USUBJID)]
  day_1[day_1 %in% ""] <- NA

  same <- (is.na(first_dose) & is.na(day_1)) | (first_dose == day_1) %in% TRUE
  if (!all(same)) stop("TRTSDT is not equal to RFSTDTC: ", paste(adsl$USUBJID[!same], collapse = ", "))
  invisible(TRUE)
}
