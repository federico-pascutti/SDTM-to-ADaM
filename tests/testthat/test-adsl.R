load_program("check_reference_date")
suppressPackageStartupMessages(load_program("adsl"))
adsl <- adam("ADSL")
dm <- sdtm("DM")
input <- list(dm = dm, ex = sdtm("EX"), ds = sdtm("DS"), ie = sdtm("IE"), vs = sdtm("VS"), qs = sdtm("QS"))
with_input <- function(...) {
  changed <- list(...)
  input[names(changed)] <- changed
  do.call(make_adsl, input)
}
randomized <- adsl$FASFL == "Y"

test_that("the file is what the program makes from the SDTM", {
  expect_equal(plain(with_input()[names(adsl)]), adsl)
})

test_that("64 subjects: 60 in both populations, 30 per arm, and 4 screen failures in none", {
  expect_setequal(adsl$USUBJID, dm$USUBJID)
  expect_equal(c(table(adsl$FASFL, adsl$SAFFL)), c(4, 0, 0, 60))
  expect_equal(c(table(adsl$TRT01P[randomized])), c("FICT-001 10 mg" = 30, "PLACEBO" = 30))
  expect_equal(adsl$TRT01A, adsl$TRT01P)
  expect_equal(adsl$TRT01PN, unname(c("FICT-001 10 mg" = 1, "PLACEBO" = 2)[adsl$TRT01P]))
  expect_equal(adsl$TRT01AN, adsl$TRT01PN)
  expect_equal(adsl$ARMNRS == "SCREEN FAILURE", !randomized)
})

test_that("the variables copied from DM have the values of DM", {
  spec <- read.csv(root_file("spec", "adam_spec.csv"))
  copied <- spec$variable[spec$dataset == "ADSL" & spec$origin == "Predecessor"]
  expect_length(copied, 13)
  source_rows <- plain(dm[match(adsl$USUBJID, dm$USUBJID), copied])
  for (name in copied) expect_equal(adsl[[name]], source_rows[[name]], info = name)
})

test_that("the dates of consent, randomization and end of study are those of DM and DS", {
  expect_equal(format(adsl$RFICDT), dm$RFICDTC[match(adsl$USUBJID, dm$USUBJID)])
  ds_date <- function(rows) rows$DSSTDTC[match(adsl$USUBJID[randomized], rows$USUBJID)]
  ds <- input$ds
  expect_equal(format(adsl$RANDDT[randomized]), ds_date(ds[ds$DSDECOD == "RANDOMIZED", ]))
  expect_equal(format(adsl$EOSDT[randomized]), ds_date(ds[ds$DSCAT == "DISPOSITION EVENT", ]))
})

test_that("the program stops at an incomplete dose date or a missing disposition event", {
  partial <- input$ex
  partial$EXENDTC[partial$USUBJID == "FICT-RHI-201-101-001" & partial$EXSEQ == 3] <- "2025-10"
  expect_error(with_input(ex = partial), "Partial or missing double-blind dose date: FICT-RHI-201-101-001$")

  ds <- input$ds
  no_event <- ds[!(ds$USUBJID == "FICT-RHI-201-101-001" & ds$DSCAT == "DISPOSITION EVENT"), ]
  expect_error(with_input(ds = no_event), "must have a disposition event")
})

test_that("the program stops at a disposition event without a term, in a randomized subject or a screen failure", {
  for (subject in c("FICT-RHI-201-101-001", "FICT-RHI-201-101-004")) {
    ds <- input$ds
    ds$DSDECOD[ds$USUBJID == subject & ds$DSCAT == "DISPOSITION EVENT"] <- ""
    expect_error(with_input(ds = ds), paste0("Disposition event without a term: ", subject, "$"))
  }
})

test_that("height, weight and body mass index are filled for all 64 subjects, screen failures included", {
  expect_false(anyNA(adsl[c("HEIGHTBL", "WEIGHTBL", "BMIBL")]))
})

test_that("101-015, who took only the run-in placebo, is in no population and has no treatment dates", {
  subject <- adsl[adsl$SUBJID == "101-015", ]
  expect_equal(c(subject$FASFL, subject$SAFFL), c("N", "N"))
  expect_true(all(is.na(subject[c("TRTSDT", "TRTEDT", "TRTDURD", "RANDDT", "TNSSBL")])))
})

test_that("TRTSDT is equal to RFSTDTC in all 64 subjects, missing in the screen failures", {
  day_1 <- dm$RFSTDTC[match(adsl$USUBJID, dm$USUBJID)]
  expect_equal(ifelse(is.na(adsl$TRTSDT), "", format(adsl$TRTSDT)), day_1)
  expect_equal(is.na(adsl$TRTSDT), !randomized)
  expect_true(check_reference_date(adsl, dm))
})

test_that("the program stops when TRTSDT and RFSTDTC differ, or only one of them is missing", {
  later <- dm
  later$RFSTDTC[1] <- format(as.Date(later$RFSTDTC[1]) + 1)
  expect_error(with_input(dm = later), "TRTSDT is not equal to RFSTDTC: FICT-RHI-201-101-001$")

  no_day_1 <- dm
  no_day_1$RFSTDTC[2] <- ""
  expect_error(with_input(dm = no_day_1), "TRTSDT is not equal to RFSTDTC: FICT-RHI-201-101-002$")

  no_dose <- input$ex[!(input$ex$USUBJID == "FICT-RHI-201-101-003" & input$ex$EPOCH == "TREATMENT"), ]
  expect_error(with_input(ex = no_dose), "TRTSDT is not equal to RFSTDTC: FICT-RHI-201-101-003$")
})

test_that("disposition: 58 completed, 2 discontinued with a reason, blank in screen failures", {
  expect_equal(as.vector(table(adsl$EOSSTT)), c(4, 58, 2))
  stopped <- adsl[adsl$EOSSTT == "DISCONTINUED", ]
  expect_equal(stopped$SUBJID, c("102-006", "103-017"))
  expect_equal(stopped$DCSREAS, c("ADVERSE EVENT", "WITHDRAWAL BY SUBJECT"))
  expect_true(all(adsl$DCSREAS[adsl$EOSSTT != "DISCONTINUED"] == ""))
  expect_equal(is.na(adsl$EOSDT), adsl$EOSSTT == "")
})

test_that("the reason for screen failure is the criterion of IE, for the 4 screen failures only", {
  expect_equal(adsl$SCRFREAS != "", !randomized)
  expect_equal(substr(adsl$SCRFREAS[!randomized], 1, 4), c("I5: ", "I5: ", "I4: ", "E2: "))
  expect_true("E2: Use of a prohibited medication within its washout period before V1" %in% adsl$SCRFREAS)

  expect_error(with_input(ie = input$ie[-1, ]), "exactly one record")
  expect_error(with_input(ie = input$ie[c(1, 1:4), ]), "exactly one record")
  other <- input$ie
  other$USUBJID[1] <- "FICT-RHI-201-101-001"
  expect_error(with_input(ie = other), "exactly one record")
})

test_that("dates and duration follow the definitions", {
  ex <- input$ex[input$ex$EPOCH == "TREATMENT", ]
  first <- tapply(ex$EXSTDTC, ex$USUBJID, min)
  last <- tapply(ex$EXENDTC, ex$USUBJID, max)
  in_study <- adsl[randomized, ]
  expect_equal(format(in_study$TRTSDT), as.vector(first[in_study$USUBJID]))
  expect_equal(format(in_study$TRTEDT), as.vector(last[in_study$USUBJID]))
  expect_equal(in_study$TRTDURD, as.numeric(in_study$TRTEDT - in_study$TRTSDT) + 1)
  expect_equal(in_study$RANDDT, in_study$TRTSDT)
})

test_that("baseline values come from V1 for height and weight, and from V2 for TNSS", {
  value <- function(data, test, test_name, visit, column) {
    rows <- data[data[[test_name]] == test & data$VISITNUM == visit, ]
    as.numeric(rows[[column]])[match(adsl$USUBJID, rows$USUBJID)]
  }
  expect_equal(adsl$HEIGHTBL, value(input$vs, "HEIGHT", "VSTESTCD", 1, "VSSTRESN"))
  expect_equal(adsl$WEIGHTBL, value(input$vs, "WEIGHT", "VSTESTCD", 1, "VSSTRESN"))
  expect_equal(adsl$BMIBL, adsl$WEIGHTBL / (adsl$HEIGHTBL / 100)^2)
  total <- value(input$qs, "TNSSTOT", "QSTESTCD", 2, "QSSTRESN")
  expect_equal(adsl$TNSSBL[randomized], total[randomized])
  expect_true(all(is.na(adsl$TNSSBL[!randomized])))
  expect_false(anyNA(adsl$TNSSBL[randomized]))
})
