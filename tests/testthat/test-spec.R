root <- test_path("..", "..")
spec <- read.csv(file.path(root, "spec", "adam_spec.csv"), na.strings = "")
parameters <- read.csv(file.path(root, "spec", "adam_parameters.csv"), na.strings = "")
sap <- readLines(file.path(root, "docs", "sap.md"))
shells <- readLines(file.path(root, "spec", "tlf_shells.md"))
datasets <- c("ADSL", "ADTNSS", "ADVS", "ADAE", "ADEX")

test_that("the specification covers the five datasets, without repeated variables", {
  expect_setequal(unique(spec$dataset), datasets)
  expect_equal(anyDuplicated(spec[c("dataset", "variable")]), 0)
  for (dataset in datasets) {
    order <- spec$order[spec$dataset == dataset]
    expect_equal(order, seq_along(order))
  }
})

test_that("every variable and parameter has a source, a derivation and a reference", {
  columns <- c("label", "type", "length", "origin", "source", "derivation", "reference")
  expect_false(anyNA(spec[columns]))
  expect_false(anyNA(parameters))
  expect_true(all(spec$origin %in% c("Predecessor", "Derived", "Assigned")))
})

test_that("names, labels and lengths fit XPT version 5", {
  expect_match(spec$variable, "^[A-Z][A-Z0-9_]{0,7}$")
  expect_true(all(nchar(spec$label) <= 40))
  expect_true(all(spec$type %in% c("Char", "Num")))
  expect_true(all(spec$length[spec$type == "Num"] == 8))
  expect_true(all(spec$length >= 1 & spec$length <= 200))
})

test_that("a variable has the same label, type and length in every dataset", {
  for (rows in split(spec, spec$variable)) {
    expect_equal(nrow(unique(rows[c("label", "type", "length")])), 1, info = rows$variable[1])
  }
})

test_that("PARAMCD follows ADaMIG 1.3 and is one-to-one with PARAM and PARAMN", {
  expect_match(parameters$PARAMCD, "^[A-Z][A-Z0-9_]{0,7}$")
  expect_true(all(nchar(parameters$PARAM) <= spec$length[spec$variable == "PARAM"][1]))
  for (rows in split(parameters, parameters$dataset)) {
    expect_equal(anyDuplicated(rows$PARAMCD), 0)
    expect_equal(anyDuplicated(rows$PARAM), 0)
    expect_equal(rows$PARAMN, seq_len(nrow(rows)))
  }
  with_parameters <- unique(spec$dataset[spec$variable == "PARAMCD"])
  expect_setequal(unique(parameters$dataset), with_parameters)
})

test_that("every SAP section named in the specification exists", {
  sections <- sub("^#+ ([0-9]+([.][0-9]+)?)[.]? .*", "\\1", grep("^#+ [0-9]", sap, value = TRUE))
  references <- c(spec$reference, parameters$reference)
  cited <- unlist(regmatches(references, gregexpr("(?<=SAP )[0-9]+([.][0-9]+)?", references, perl = TRUE)))
  expect_gt(length(cited), 0)
  expect_equal(setdiff(cited, sections), character())
})

test_that("the SAP and the shells list the same tables, all made from ADaM datasets", {
  in_sap <- regmatches(sap, regexpr("(?<=^\\| )14[.][0-9.]+(?= \\|)", sap, perl = TRUE))
  in_shells <- regmatches(shells, regexpr("(?<=^## )14[.][0-9.]+(?= )", shells, perl = TRUE))
  expect_equal(in_shells, in_sap)
  used <- unlist(regmatches(shells, gregexpr("\\bAD[A-Z]{2,6}\\b", shells, perl = TRUE)))
  expect_setequal(setdiff(used, "ADM"), datasets)
})

test_that("the efficacy footnote is the same in the SAP and the shells", {
  footnote <- "Simulated data from a fictional study. The analysis method was chosen after the data had been seen."
  expect_true(any(grepl(footnote, sap, fixed = TRUE)))
  expect_true(any(grepl(footnote, shells, fixed = TRUE)))
})

test_that("the datasets have the approved labels, different from each other and not longer than 40 characters", {
  labels <- read.csv(file.path(root, "spec", "adam_datasets.csv"))
  expect_equal(setNames(labels$label, labels$dataset), c(
    ADSL = "Subject-Level Analysis Dataset", ADTNSS = "TNSS Analysis Dataset", ADVS = "Vital Signs Analysis Dataset",
    ADAE = "Adverse Events Analysis Dataset", ADEX = "Exposure Analysis Dataset"
  ))
  expect_true(all(nchar(labels$label) <= 40))
})
