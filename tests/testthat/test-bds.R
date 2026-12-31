# ADTNSS and ADVS. Expected values are calculated here from the SDTM, without the functions of the programs.
suppressPackageStartupMessages({
  load_program("bds")
  load_program("adtnss")
  load_program("advs")
})
adsl <- adam("ADSL")
adtnss <- adam("ADTNSS")
advs <- adam("ADVS")
parameters <- read.csv(root_file("spec", "adam_parameters.csv"))
tnss_parameters <- read_parameters("ADTNSS", root_file("spec", "adam_parameters.csv"))
qs <- sdtm("QS")
vs <- sdtm("VS")
in_study <- adsl$USUBJID[adsl$FASFL == "Y"]

# Two subjects are enough for the tests of the stops: one completer and one with early termination
two <- c("FICT-RHI-201-101-001", "FICT-RHI-201-102-006")
small_qs <- qs[qs$USUBJID %in% two, ]
make_small <- function(data = small_qs) make_adtnss(data, adsl[adsl$USUBJID %in% two, ], tnss_parameters)

test_that("the files are what the programs make from the SDTM and ADSL", {
  expect_equal(plain(make_adtnss(qs, adsl, tnss_parameters)[names(adtnss)]), adtnss)
  expect_equal(plain(make_advs(vs, adsl, read_parameters("ADVS", root_file("spec", "adam_parameters.csv")))[names(advs)]), advs)
})

observed <- list(
  ADTNSS = list(data = adtnss[adtnss$DTYPE == "", ], source = qs, domain = "QS"),
  ADVS = list(data = advs, source = vs, domain = "VS")
)
for (dataset in names(observed)) {
  data <- observed[[dataset]]$data
  domain <- observed[[dataset]]$domain
  source_rows <- observed[[dataset]]$source
  column <- function(name) source_rows[[paste0(domain, name)]]
  known <- parameters[parameters$dataset == dataset, ]
  source_rows <- source_rows[source_rows$USUBJID %in% in_study & column("TESTCD") %in% known$PARAMCD, ]

  test_that(paste(dataset, "has every SDTM record of its subjects and parameters once, with its values"), {
    expect_setequal(paste(data$USUBJID, data$SRCSEQ), paste(source_rows$USUBJID, column("SEQ")))
    row <- match(paste(data$USUBJID, data$SRCSEQ), paste(source_rows$USUBJID, column("SEQ")))
    expect_equal(data$PARAMCD, column("TESTCD")[row])
    expect_equal(data$AVAL, as.numeric(column("STRESN"))[row])
    expect_equal(data$VISITNUM, as.numeric(source_rows$VISITNUM)[row])
    expect_equal(data$VISIT, as.vector(source_rows$VISIT)[row])
    expect_equal(data[[paste0(domain, "DTC")]], as.vector(column("DTC"))[row])
    expect_equal(format(data$ADT), as.vector(column("DTC"))[row])
    expect_equal(unique(data$SRCDOM), domain)
    expect_equal(unique(data$SRCVAR), paste0(domain, "STRESN"))
  })

  test_that(paste(dataset, "has the parameters of the specification"), {
    row <- match(data$PARAMCD, known$PARAMCD)
    expect_setequal(data$PARAMCD, known$PARAMCD)
    expect_equal(data$PARAM, known$PARAM[row])
    expect_equal(data$PARAMN, as.numeric(known$PARAMN)[row])
  })

  test_that(paste(dataset, "has the visits of SAP 3.3, inside their windows, and study days without Day 0"), {
    names_by_number <- c("1" = "Screening", "2" = "Baseline", "3" = "Week 2", "4" = "Week 4", "90" = "Early Termination")
    expect_equal(data$AVISIT, unname(names_by_number[as.character(data$VISITNUM)]))
    expect_equal(data$AVISITN, data$VISITNUM)
    days <- as.numeric(data$ADT - data$TRTSDT)
    expect_equal(data$ADY, ifelse(days >= 0, days + 1, days))
    first <- c("1" = -9, "2" = 1, "3" = 12, "4" = 26, "90" = 2)[as.character(data$AVISITN)]
    last <- c("1" = -5, "2" = 1, "3" = 18, "4" = 32, "90" = Inf)[as.character(data$AVISITN)]
    expect_true(all(data$ADY >= first & data$ADY <= last))
  })

  test_that(paste(dataset, "has one baseline per subject and parameter, always at V2, and CHG only after it"), {
    baseline <- data[data$ABLFL == "Y", ]
    expect_equal(nrow(baseline), length(in_study) * nrow(known))
    expect_equal(anyDuplicated(baseline[c("USUBJID", "PARAMCD")]), 0)
    expect_true(all(baseline$VISITNUM == 2))
    at_v2 <- source_rows[source_rows$VISITNUM == 2, ]
    code <- at_v2[[paste0(domain, "TESTCD")]]
    row <- match(paste(data$USUBJID, data$PARAMCD), paste(at_v2$USUBJID, code))
    expect_equal(data$BASE, as.numeric(at_v2[[paste0(domain, "STRESN")]])[row])
    expect_equal(data$CHG, ifelse(data$AVISITN > 2, data$AVAL - data$BASE, NA))
  })

  test_that(paste(dataset, "has ANL01FL on the observed records of Baseline, Week 2 and Week 4"), {
    expect_equal(data$ANL01FL, ifelse(data$AVISITN %in% 2:4, "Y", ""))
  })
}

test_that("ASEQ is 1 to n in the order of the specification", {
  for (data in list(adtnss, advs)) {
    for (rows in split(data, data$USUBJID)) {
      expect_equal(rows$ASEQ, seq_len(nrow(rows)))
      expect_equal(order(rows$PARAMN, rows$AVISITN), seq_len(nrow(rows)))
    }
  }
})

test_that("the total score is the sum of the 4 items, on every record", {
  key <- paste(adtnss$USUBJID, adtnss$AVISITN)
  items <- adtnss$PARAMCD != "TNSSTOT"
  expect_true(all(table(key[items]) == 4))
  sums <- tapply(adtnss$AVAL[items], key[items], sum)
  expect_equal(adtnss$AVAL[!items], as.vector(sums[key[!items]]))
})

test_that("Week 4: 58 observed records per parameter in the primary analysis, 60 in the sensitivity analysis", {
  week_4 <- adtnss[adtnss$AVISITN == 4, ]
  expect_equal(as.vector(table(week_4$PARAMCD[week_4$ANL01FL == "Y"])), rep(58, 5))
  expect_equal(as.vector(table(week_4$PARAMCD[week_4$ANL02FL == "Y"])), rep(60, 5))
  expect_true(all(adtnss$ANL02FL[adtnss$AVISITN != 4] == ""))
  total <- week_4[week_4$PARAMCD == "TNSSTOT" & week_4$ANL01FL == "Y", ]
  expect_equal(as.vector(table(total$TRTP)), c(30, 28))
})

test_that("the LOCF records are copies of the Early Termination records of 102-006 and 103-017", {
  locf <- adtnss[adtnss$DTYPE != "", ]
  expect_equal(unique(locf$DTYPE), "LOCF")
  expect_equal(as.vector(table(locf$USUBJID)), c(5, 5))
  expect_equal(unique(locf$USUBJID), c("FICT-RHI-201-102-006", "FICT-RHI-201-103-017"))
  expect_true(all(locf$AVISIT == "Week 4" & locf$ANL01FL == "" & locf$ANL02FL == "Y"))
  original <- adtnss[adtnss$AVISITN == 90, ]
  same <- setdiff(names(adtnss), c("ASEQ", "AVISIT", "AVISITN", "DTYPE", "ANL01FL", "ANL02FL"))
  expect_equal(plain(locf[same]), plain(original[same]))
})

test_that("the program stops one day outside each window, and not at its limits", {
  at <- function(visit, day) {
    derive_analysis_visit(data.frame(USUBJID = "X", VISIT = visit, ADY = day))$AVISIT
  }
  limits <- data.frame(
    visit = c("SCREENING", "BASELINE", "WEEK 2", "WEEK 4"), name = c("Screening", "Baseline", "Week 2", "Week 4"),
    first = c(-9, 1, 12, 26), last = c(-5, 1, 18, 32)
  )
  for (i in seq_len(nrow(limits))) {
    visit <- limits$visit[i]
    expect_equal(at(visit, limits$first[i]), limits$name[i])
    expect_equal(at(visit, limits$last[i]), limits$name[i])
    expect_error(at(visit, limits$first[i] - 1), "outside its window", info = visit)
    expect_error(at(visit, limits$last[i] + 1), "outside its window", info = visit)
  }
  expect_equal(at("EARLY TERMINATION", 2), "Early Termination")
  expect_error(at("EARLY TERMINATION", 1), "outside its window")
})

test_that("the whole program stops at a visit outside its window, an unknown visit or a partial date", {
  change <- function(visit, column, value) {
    small_qs[small_qs$VISIT == visit & small_qs$USUBJID == two[1], column] <- value
    small_qs
  }
  day_33 <- format(adsl$TRTSDT[adsl$USUBJID == two[1]] + 32)
  expect_error(make_small(change("WEEK 4", "QSDTC", day_33)), "outside its window: FICT-RHI-201-101-001 WEEK 4$")
  expect_error(make_small(change("WEEK 2", "VISIT", "UNSCHEDULED")), "Unknown visit: UNSCHEDULED")
  expect_error(make_small(change("WEEK 2", "QSDTC", "2025-09")), "Partial or missing visit date")
})

test_that("the program stops when a subject has neither Week 4 nor Early Termination, also with no records at all", {
  without <- small_qs[!(small_qs$USUBJID == two[1] & small_qs$VISIT == "WEEK 4"), ]
  expect_error(make_small(without), "No Week 4 and no Early Termination record: FICT-RHI-201-101-001")
  expect_error(make_small(small_qs[small_qs$USUBJID != two[1], ]), "No Week 4 and no Early Termination record: FICT-RHI-201-101-001")
})

test_that("a missing item gives no total, no baseline flag and no analysis flag at that visit", {
  missing_at <- function(visit) {
    small_qs$QSSTRESN[small_qs$USUBJID == two[1] & small_qs$VISIT == visit & small_qs$QSTESTCD == "TNSS01"] <- NA
    data <- plain(make_small(small_qs))
    data[data$USUBJID == two[1], ]
  }
  week_2 <- missing_at("WEEK 2")
  expect_equal(week_2$AVISITN[week_2$PARAMCD == "TNSSTOT"], c(1, 2, 4))
  expect_equal(week_2$ANL01FL[week_2$PARAMCD == "TNSS01" & week_2$AVISITN == 3], "")
  baseline <- missing_at("BASELINE")
  item <- baseline[baseline$PARAMCD == "TNSS01", ]
  expect_true(all(item$ABLFL == "") && all(is.na(item$BASE)) && all(is.na(item$CHG)))

  # At Week 4 there is no total to analyze, and no early termination visit to use in its place
  expect_error(missing_at("WEEK 4"), "No Week 4 and no Early Termination record: FICT-RHI-201-101-001 TNSSTOT")
})

test_that("a missing value has no analysis flag in ADTNSS and ADVS", {
  item <- small_qs[small_qs$USUBJID == two[1] & small_qs$QSTESTCD == "TNSS01", ]
  item$QSSTRESN[item$VISIT == "WEEK 4"] <- NA
  one <- make_adtnss(item, adsl[adsl$USUBJID == two[1], ], tnss_parameters[tnss_parameters$PARAMCD == "TNSS01", ])
  expect_equal(plain(one)$ANL01FL, c("", "Y", "Y", ""))
  expect_equal(plain(one)$ANL02FL, rep("", 4))

  pulse <- vs[vs$USUBJID == two[1] & vs$VSTESTCD == "PULSE", ]
  pulse$VSSTRESN[pulse$VISIT == "WEEK 2"] <- NA
  one <- make_advs(pulse, adsl, read_parameters("ADVS", root_file("spec", "adam_parameters.csv")))
  expect_equal(plain(one)$ANL01FL, c("", "Y", "", "Y"))
})
