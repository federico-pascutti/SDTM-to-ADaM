# Rules of the ADaM Implementation Guide 1.3 (ADaMIG) and of the ADaM structure for occurrence data 1.1 (OCCDS), read in
# their variable tables. Each test names the variables that it checks; some tests are stricter than the text. The rules
# were chosen and programmed for this project: they are not the CDISC ADaM conformance rules. See docs/adam_conformance.md.
adsl <- adam("ADSL")
adtnss <- adam("ADTNSS")
advs <- adam("ADVS")
adae <- adam("ADAE")
adex <- adam("ADEX")
bds <- list(ADTNSS = adtnss, ADVS = advs, ADEX = adex)
all_datasets <- c(list(ADSL = adsl, ADAE = adae), bds)

one_to_one <- function(x, y) {
  pairs <- unique(data.frame(x, y))
  !anyDuplicated(pairs$x) && !anyDuplicated(pairs$y)
}
filled <- function(x) !is.na(x) & x != ""

test_that("ADaMIG, ADSL: the required variables are present, and there is one record per subject", {
  required <- c("STUDYID", "USUBJID", "SUBJID", "SITEID", "AGE", "AGEU", "SEX", "RACE", "ARM", "TRT01P")
  expect_equal(setdiff(required, names(adsl)), character())
  expect_equal(anyDuplicated(adsl$USUBJID), 0)
})

test_that("ADaMIG, TRTSDT, TRTEDT and RANDDT: present, because there is a study drug and randomization", {
  expect_equal(setdiff(c("TRTSDT", "TRTEDT", "RANDDT"), names(adsl)), character())
  expect_false(anyNA(adsl[adsl$FASFL == "Y", c("TRTSDT", "TRTEDT", "RANDDT")]))
})

test_that("ADaMIG, population flags of ADSL: at least one, and never blank", {
  flags <- intersect(c("FASFL", "SAFFL"), names(adsl))
  expect_gt(length(flags), 0)
  for (flag in flags) expect_true(all(adsl[[flag]] %in% c("Y", "N")), info = flag)
})

test_that("ADaMIG, DCSREAS: blank for subjects who completed the study", {
  expect_false(any(filled(adsl$DCSREAS[adsl$EOSSTT == "COMPLETED"])))
})

test_that("ADaMIG, TRTxxPN, TRTxxAN, TRTPN and TRTAN: one-to-one with the text, and both filled or both blank", {
  pairs <- list(ADSL = c("TRT01P", "TRT01PN"), ADSL = c("TRT01A", "TRT01AN"), ADTNSS = c("TRTP", "TRTPN"),
    ADVS = c("TRTA", "TRTAN"), ADEX = c("TRTA", "TRTAN"), ADAE = c("TRTA", "TRTAN"))
  for (i in seq_along(pairs)) {
    data <- all_datasets[[names(pairs)[i]]][pairs[[i]]]
    expect_true(one_to_one(data[[1]], data[[2]]), info = names(pairs)[i])
    expect_equal(filled(data[[1]]), filled(data[[2]]), info = names(pairs)[i])
  }
})

test_that("ADaMIG, TRTP and TRTA: equal to a treatment of the subject in ADSL", {
  expect_equal(adtnss$TRTP, adsl$TRT01P[match(adtnss$USUBJID, adsl$USUBJID)])
  for (data in list(advs, adex, adae)) expect_equal(data$TRTA, adsl$TRT01A[match(data$USUBJID, adsl$USUBJID)])
})

test_that("ADaMIG, PARAM, PARAMCD and PARAMN: filled on every record, valid names, one-to-one", {
  for (name in names(bds)) {
    data <- bds[[name]]
    expect_true(all(filled(data$PARAM) & filled(data$PARAMCD) & filled(data$PARAMN)), info = name)
    expect_match(data$PARAMCD, "^[A-Z][A-Z0-9_]{0,7}$")
    expect_true(all(nchar(data$PARAM) <= 200), info = name)
    expect_true(one_to_one(data$PARAM, data$PARAMCD), info = name)
    expect_true(one_to_one(data$PARAM, data$PARAMN), info = name)
  }
})

test_that("ADaMIG, AVISITN: one-to-one with AVISIT", {
  for (data in list(adtnss, advs)) expect_true(one_to_one(data$AVISIT, data$AVISITN))
})

test_that("ADaMIG, ABLFL and BASE: one baseline record per subject and parameter, and BASE is its AVAL", {
  for (data in list(adtnss, advs)) {
    key <- paste(data$USUBJID, data$PARAMCD)
    baseline <- data[data$ABLFL == "Y", ]
    baseline_key <- paste(baseline$USUBJID, baseline$PARAMCD)
    expect_equal(anyDuplicated(baseline_key), 0)
    expect_equal(data$BASE, baseline$AVAL[match(key, baseline_key)])
  }
})

test_that("ADaMIG, CHG: AVAL - BASE on every record after baseline, analyzed or not", {
  for (data in list(adtnss, advs)) {
    after <- data$AVISITN > 2
    expect_gt(sum(after), 0)
    expect_equal(data$CHG[after], data$AVAL[after] - data$BASE[after])
  }
})

test_that("ADaMIG, DTYPE: filled on the records with an imputed value, and only there", {
  # A record is imputed when its visit is not the one at which the value was collected
  imputed <- adtnss$AVISIT == "Week 4" & adtnss$VISIT != "WEEK 4"
  expect_gt(sum(imputed), 0)
  expect_equal(adtnss$DTYPE, ifelse(imputed, "LOCF", ""))
})

test_that("ADaMIG, ASEQ: unique in each subject", {
  for (name in names(bds)) expect_equal(anyDuplicated(bds[[name]][c("USUBJID", "ASEQ")]), 0, info = name)
})

test_that("ADaMIG, SRCDOM, SRCVAR and SRCSEQ: lead to the SDTM record that holds the value", {
  for (data in list(adtnss, advs)) {
    domain <- unique(data$SRCDOM)
    variable <- unique(data$SRCVAR)
    expect_length(c(domain, variable), 2)
    source <- sdtm(domain)
    row <- match(paste(data$USUBJID, data$SRCSEQ), paste(source$USUBJID, source[[paste0(domain, "SEQ")]]))
    expect_equal(data$AVAL, as.vector(source[[variable]][row]))
  }
})

test_that("ADaMIG, ADY, ASTDY and AENDY: days from the anchor date, which is TRTSDT in this study (SAP 3.2)", {
  days <- function(date, anchor) as.numeric(date - anchor) + (date >= anchor)
  for (data in list(adtnss, advs)) expect_equal(data$ADY, days(data$ADT, data$TRTSDT))
  expect_equal(adae$ASTDY, days(adae$ASTDT, adae$TRTSDT))
  expect_equal(adae$AENDY, days(adae$AENDT, adae$TRTSDT))
})

test_that("ADaMIG and OCCDS, ASTDTF: filled when the start date was imputed, and only then", {
  expect_equal(adae$ASTDTF, ifelse(nchar(adae$AESTDTC) < 10, "D", ""))
})

test_that("OCCDS, adverse events: required variables, AESEQ of SDTM, and ASEVN from low to high", {
  required <- c("STUDYID", "USUBJID", "AESEQ", "AETERM", "AEDECOD", "AEBODSYS", "AEBDSYCD", "AELLT", "AELLTCD", "AEPTCD", "AEHLT",
    "AEHLTCD", "AEHLGT", "AEHLGTCD", "AESOC", "AESOCCD", "AESTDTC", "ASTDT", "AEENDTC", "AENDT", "ASTDY", "AENDY", "TRTEMFL",
    "AESER", "AEREL")
  expect_equal(setdiff(required, names(adae)), character())
  ae <- sdtm("AE")
  expect_setequal(paste(adae$USUBJID, adae$AESEQ), paste(ae$USUBJID, ae$AESEQ))
  expect_equal(adae$ASEVN, match(adae$ASEV, c("MILD", "MODERATE", "SEVERE")))
})
