source(root_file("qc", "compare_adsl.R"), local = TRUE)
second <- local({
  old <- setwd(root_file())
  on.exit(setwd(old))
  result <- new.env()
  source(file.path("qc", "qc_adsl.R"), local = result)
  result$qc_adsl
})
main <- haven::read_xpt(root_file("data", "adam", "adsl.xpt"))
differs <- function(changed) diffdf::diffdf_has_issues(compare_adsl(main, changed))

test_that("both programs of ADSL give the same dataset", {
  expect_false(differs(second))
  expect_equal(names(second), names(main))
})

test_that("the comparison finds a difference in a value, a missing value, a type, a label, a format or a record", {
  change <- function(name, edit) {
    second[[name]] <- edit(second[[name]])
    second
  }
  expect_true(differs(change("BMIBL", function(x) replace(x, 1, x[1] + 1e-6))))
  expect_true(differs(change("TRTSDT", function(x) replace(x, 1, x[1] + 1))))
  expect_true(differs(change("DCSREAS", function(x) replace(x, 1, "OTHER"))))
  expect_true(differs(change("TNSSBL", function(x) replace(x, 1, NA))))
  expect_true(differs(change("AGE", function(x) structure(as.character(x), label = attr(x, "label")))))
  expect_true(differs(change("AGE", function(x) structure(x, label = "Other"))))
  expect_true(differs(change("TRTSDT", function(x) structure(x, format.sas = NULL))))
  expect_true(differs(second[-1, ]))
  expect_warning(expect_true(differs(second[names(second) != "AGE"])), "variables or their order differ")
})

test_that("the second program uses base R and haven only, and does not use the first program or its output", {
  code <- getParseData(parse(root_file("qc", "qc_adsl.R"), keep.source = TRUE))
  expect_setequal(code$text[code$token == "SYMBOL_PACKAGE"], "haven")
  loaders <- c("library", "require", "source", "sys.source", "loadNamespace", "requireNamespace", "attachNamespace", "getNamespace",
               "read_adam", "make_adsl", "readRDS", "load", "get", "eval", "parse")
  words <- gsub("^[\"'`]|[\"'`]$", "", code$text)
  expect_equal(intersect(words, loaders), character())
  expect_false(any(grepl("data/adam|read_adam|\"adam\"|\"R\"", code$text[code$token == "STR_CONST"])))
})
