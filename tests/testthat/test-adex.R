suppressPackageStartupMessages({
  load_program("bds")
  load_program("adex")
})
adsl <- adam("ADSL")
adex <- adam("ADEX")
da <- sdtm("DA")
parameters <- read_parameters("ADEX", root_file("spec", "adam_parameters.csv"))
value <- function(subject, code) adex$AVAL[adex$USUBJID == paste0("FICT-RHI-201-", subject) & adex$PARAMCD == code]

test_that("the file is what the program makes from the SDTM and ADSL", {
  expect_equal(plain(make_adex(da, adsl, parameters)[names(adex)]), adex)
})

test_that("each of the 60 subjects has the 3 parameters, with ASEQ in their order", {
  expect_setequal(adex$USUBJID, adsl$USUBJID[adsl$SAFFL == "Y"])
  expect_equal(adex$PARAMCD, rep(c("TRTDUR", "TABTAKEN", "COMPL"), 60))
  expect_equal(adex$PARAM, rep(parameters$PARAM, 60))
  expect_equal(adex$PARAMN, rep(c(1, 2, 3), 60))
  expect_equal(adex$ASEQ, adex$PARAMN)
})

test_that("compliance calculated by hand in 3 subjects, from the counts in DA and the dates in EX", {
  # 101-001: bottles 28 - 15 and 28 - 15; 2025-09-09 to 2025-10-07 is 29 days
  # 102-006: one bottle, 28 - 22; 7 days
  # 103-017: bottles 28 - 14 and 28 - 19; 24 days
  expect_equal(c(value("101-001", "TRTDUR"), value("101-001", "TABTAKEN")), c(29, 26))
  expect_equal(value("101-001", "COMPL"), 100 * 26 / 29)
  expect_equal(c(value("102-006", "TRTDUR"), value("102-006", "TABTAKEN")), c(7, 6))
  expect_equal(value("102-006", "COMPL"), 100 * 6 / 7)
  expect_equal(c(value("103-017", "TRTDUR"), value("103-017", "TABTAKEN")), c(24, 23))
  expect_equal(value("103-017", "COMPL"), 100 * 23 / 24)
})

test_that("in every subject, tablets come from the double-blind bottles only", {
  # Double-blind bottles have a reference that starts with B, run-in bottles with R
  double_blind <- da[substr(da$DAREFID, 1, 1) == "B", ]
  sign <- ifelse(double_blind$DATESTCD == "DISPAMT", 1, -1)
  taken <- tapply(sign * double_blind$DASTRESN, double_blind$USUBJID, sum)
  tablets <- adex[adex$PARAMCD == "TABTAKEN", ]
  expect_equal(tablets$AVAL, as.vector(taken[tablets$USUBJID]))
  days <- adsl$TRTDURD[match(tablets$USUBJID, adsl$USUBJID)]
  expect_equal(adex$AVAL[adex$PARAMCD == "TRTDUR"], days)
  expect_equal(adex$AVAL[adex$PARAMCD == "COMPL"], 100 * tablets$AVAL / days)
})

test_that("the program stops when a double-blind bottle has no returned count, or a subject has no bottle", {
  returned <- da$DAREFID == "B0059" & da$DATESTCD == "RETAMT"
  expect_equal(sum(returned), 1)
  expect_error(make_adex(da[!returned, ], adsl, parameters), "Double-blind bottle without a count: FICT-RHI-201-102-006 B0059")
  empty <- da
  empty$DASTRESN[returned] <- NA
  expect_error(make_adex(empty, adsl, parameters), "Double-blind bottle without a count: FICT-RHI-201-102-006 B0059")
  none <- da[!(da$USUBJID == "FICT-RHI-201-102-006" & da$DAREFID == "B0059"), ]
  expect_error(make_adex(none, adsl, parameters), "No double-blind bottle: FICT-RHI-201-102-006")
  run_in <- da$DAREFID == "R0027" & da$DATESTCD == "RETAMT"
  expect_no_error(make_adex(da[!run_in, ], adsl, parameters))
})

test_that("the program stops when a bottle has no dispensed count, or was returned but not dispensed", {
  dispensed <- da$DAREFID == "B0059" & da$DATESTCD == "DISPAMT"
  empty <- da
  empty$DASTRESN[dispensed] <- NA
  expect_error(make_adex(empty, adsl, parameters), "Double-blind bottle without a count: FICT-RHI-201-102-006 B0059")
  expect_error(make_adex(da[!dispensed, ], adsl, parameters), "Bottle returned but not dispensed: FICT-RHI-201-102-006 B0059")
})

test_that("the treatment is the one received", {
  adsl$TRT01A[adsl$USUBJID == "FICT-RHI-201-101-001"] <- "OTHER"
  changed <- make_adex(da, adsl, parameters)
  expect_equal(unique(changed$TRTA[changed$USUBJID == "FICT-RHI-201-101-001"]), "OTHER")
})
