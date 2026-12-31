load_program("check_reference_date")
suppressPackageStartupMessages(load_program("adae"))
adsl <- adam("ADSL")
adae <- adam("ADAE")
ae <- sdtm("AE")
dm <- sdtm("DM")
row <- match(paste(adae$USUBJID, adae$AESEQ), paste(ae$USUBJID, ae$AESEQ))
make_with <- function(event, column, value) {
  ae[event, column] <- value
  make_adae(ae, adsl, dm)
}

test_that("the file is what the program makes from the SDTM and ADSL", {
  expect_equal(plain(make_adae(ae, adsl, dm)[names(adae)]), adae)
})

test_that("every adverse event is there once, with the values of the SDTM", {
  expect_setequal(paste(adae$USUBJID, adae$AESEQ), paste(ae$USUBJID, ae$AESEQ))
  spec <- read.csv(root_file("spec", "adam_spec.csv"))
  copied <- spec$variable[spec$dataset == "ADAE" & grepl("^AE[.]", spec$source) & spec$origin == "Predecessor"]
  expect_gt(length(copied), 20)
  for (name in copied) expect_equal(adae[[name]], plain(ae)[[name]][row], info = name)
})

test_that("83 of 89 events are treatment-emergent: 47 with FICT-001 and 36 with placebo", {
  emergent <- adae$TRTEMFL == "Y"
  expect_equal(sum(emergent), 83)
  expect_equal(sum(emergent & adae$TRTA == "FICT-001 10 mg"), 47)
  expect_equal(sum(emergent & adae$TRTA == "PLACEBO"), 36)
  day_1 <- as.Date(dm$RFSTDTC[match(adae$USUBJID, dm$USUBJID)])
  expect_equal(adae$TRTEMFL, ifelse(adae$ASTDT >= day_1, "Y", ""))
})

test_that("the literal rule: events after the last dose count, events before Day 1 that continue do not", {
  after <- adae$ASTDT > adae$TRTEDT
  expect_equal(sum(after), 5)
  expect_true(all(adae$ASTDT[after] == adae$TRTEDT[after] + 1 & adae$TRTEMFL[after] == "Y"))
  continue <- adae$ASTDT < adae$TRTSDT & (is.na(adae$AENDT) | adae$AENDT >= adae$TRTSDT)
  expect_equal(sum(continue), 5)
  expect_true(all(adae$TRTEMFL[continue] == ""))
  at_day_1 <- which(ae$USUBJID == "FICT-RHI-201-101-005")[1]
  moved <- function(days) {
    event <- make_with(at_day_1, "AESTDTC", format(as.Date("2025-09-27") + days))
    plain(event)$TRTEMFL[event$USUBJID == ae$USUBJID[at_day_1] & event$AESEQ == ae$AESEQ[at_day_1]]
  }
  expect_equal(c(moved(-1), moved(0), moved(1)), c("", "Y", "Y"))
})

test_that("two partial start dates are set to the first day of the month, and the flag does not depend on the day", {
  imputed <- adae[adae$ASTDTF != "", ]
  expect_equal(imputed$USUBJID, c("FICT-RHI-201-101-005", "FICT-RHI-201-102-005"))
  expect_equal(imputed$AESTDTC, rep("2025-10", 2))
  expect_equal(imputed$ASTDT, rep(as.Date("2025-10-01"), 2))
  expect_equal(imputed$ASTDTF, rep("D", 2))
  expect_true(all(format(imputed$TRTSDT, "%Y-%m") == "2025-09"))
  expect_equal(imputed$TRTEMFL, rep("Y", 2))
  complete <- adae$ASTDTF == ""
  expect_equal(format(adae$ASTDT[complete]), adae$AESTDTC[complete])
})

test_that("end dates and study days follow the definitions, without Day 0", {
  expect_equal(ifelse(is.na(adae$AENDT), "", format(adae$AENDT)), adae$AEENDTC)
  day <- function(date) {
    days <- as.numeric(date - adae$TRTSDT)
    ifelse(days >= 0, days + 1, days)
  }
  expect_equal(adae$ASTDY, day(adae$ASTDT))
  expect_equal(adae$AENDY, day(adae$AENDT))
})

test_that("severity is the one of the SDTM, with its number", {
  expect_equal(adae$ASEV, as.vector(ae$AESEV)[row])
  expect_equal(adae$ASEVN, unname(c(MILD = 1, MODERATE = 2, SEVERE = 3)[adae$AESEV]))
})

test_that("the program stops at the dates that have no rule", {
  event <- which(ae$USUBJID == "FICT-RHI-201-101-005")[1]
  expect_error(make_with(event, "AESTDTC", "2025-09"), "not after the month of Day 1: FICT-RHI-201-101-005")
  expect_error(make_with(event, "AESTDTC", "2025-08"), "not after the month of Day 1: FICT-RHI-201-101-005")
  expect_error(make_with(event, "AESTDTC", "2025"), "Start date without a month: FICT-RHI-201-101-005")
  expect_error(make_with(event, "AESTDTC", ""), "Start date without a month: FICT-RHI-201-101-005")
  expect_error(make_with(event, "AEENDTC", "2025-10"), "Partial end date: FICT-RHI-201-101-005")
  expect_error(make_with(event, "AESEV", ""), "Missing or unknown severity")
})

test_that("the program stops before TRTEMFL when TRTSDT and RFSTDTC differ", {
  dm$RFSTDTC[1] <- format(as.Date(dm$RFSTDTC[1]) + 1)
  expect_error(make_adae(ae, adsl, dm), "TRTSDT is not equal to RFSTDTC: FICT-RHI-201-101-001$")
})

test_that("only subjects of the safety population are included, with the treatment received", {
  event <- which(ae$USUBJID == "FICT-RHI-201-101-005")[1]
  expect_equal(nrow(make_with(event, "USUBJID", "FICT-RHI-201-101-004")), 88)
  expect_error(make_with(event, "USUBJID", "FICT-RHI-201-999-999"), "not in ADSL: FICT-RHI-201-999-999")

  adsl$TRT01A[adsl$USUBJID == "FICT-RHI-201-101-005"] <- "OTHER"
  changed <- make_adae(ae, adsl, dm)
  expect_equal(unique(changed$TRTA[changed$USUBJID == "FICT-RHI-201-101-005"]), "OTHER")
})

test_that("an event that starts before Day 1 and is still ongoing is not treatment-emergent", {
  event <- which(ae$USUBJID == "FICT-RHI-201-101-005")[1]
  ae$AEENDTC[event] <- ""
  ae$AESTDTC[event] <- "2025-09-26"
  changed <- plain(make_adae(ae, adsl, dm))
  expect_equal(changed$TRTEMFL[changed$USUBJID == ae$USUBJID[event] & changed$AESEQ == ae$AESEQ[event]], "")
})
