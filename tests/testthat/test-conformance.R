# qc/check_conformance.R finds an error of each kind, and no error in the files
load_program("write_adam")
source(root_file("qc", "check_conformance.R"), local = TRUE)

read_file <- function(dataset) haven::read_xpt(root_file("data", "adam", paste0(tolower(dataset), ".xpt")))
check_file <- function(dataset, change = identity, lengths = stored_lengths(root_file("data", "adam", paste0(tolower(dataset), ".xpt")))) {
  spec <- read_spec(dataset, root_file("spec", "adam_spec.csv"))
  labels <- read_dataset_labels(root_file("spec", "adam_datasets.csv"))
  suppressMessages(check_dataset(change(read_file(dataset)), lengths, dataset, spec, labels))$result
}

test_that("all files pass, and the saved result is the current one", {
  datasets <- c("ADSL", "ADTNSS", "ADVS", "ADAE", "ADEX")
  results <- unlist(lapply(datasets, check_file))
  expect_equal(results, rep("pass", 35))
  saved <- read.csv(root_file("qc", "adam_conformance.csv"))
  expect_equal(saved$dataset, rep(datasets, each = 7))
  expect_equal(saved$result, results)
})

test_that("each check fails when the file is wrong", {
  failed <- function(...) which(check_file("ADEX", ...) != "pass")
  lengths <- stored_lengths(root_file("data", "adam", "adex.xpt"))
  expect_true(1 %in% failed(function(x) { attr(x$AVAL, "label") <- strrep("a", 41); x }))
  expect_equal(failed(function(x) x[c(2, 1, 3:ncol(x))])[1], 2)
  expect_true(2 %in% failed(function(x) x[-3]))
  expect_true(3 %in% failed(function(x) { x$AGE <- as.character(x$AGE); x }))
  expect_equal(failed(function(x) { attr(x$AVAL, "label") <- "Other"; x }), 4)
  expect_equal(failed(lengths = replace(lengths, 1, 99L)), 5)
  expect_equal(failed(function(x) { attr(x$TRTSDT, "haven_meta") <- attr(x$AGE, "haven_meta"); x }), 6)
  expect_equal(failed(function(x) { attr(x, "label") <- "Other"; x }), 7)
})
