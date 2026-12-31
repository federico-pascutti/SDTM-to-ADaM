root <- test_path("..", "..")
source(file.path(root, "R", "read_adam.R"), local = TRUE)
source(file.path(root, "R", "check_table_sources.R"), local = TRUE)

reads_in <- function(...) {
  file <- tempfile(fileext = ".R")
  on.exit(unlink(file))
  writeLines(c(...), file)
  find_other_reads(file)
}

test_that("table programs read data only with read_adam()", {
  files <- list.files(file.path(root, "R", "tables"), pattern = "[.][Rr]$", full.names = TRUE, recursive = TRUE)
  expect_null(find_other_reads(files))
})

test_that("the check accepts a program that uses read_adam()", {
  expect_null(reads_in(
    'source("R/read_adam.R")',
    'source("R/tables/helpers.R")',
    '# haven::read_xpt("data/sdtm/ie.xpt") in a comment is not a read',
    'data <- read_adam("ADSL")',
    'both <- lapply(c("ADSL", "ADAE"), read_adam)',
    'gt::gtsave(gt::gt(data), file = file.path("output", "tables", "t.html"))'
  ))
})

test_that("the check finds every other way to read data", {
  programs <- c(
    'x <- haven::read_xpt("data/adam/adsl.xpt")',
    'x <- read_xpt(file.path("data", paste0("sd", "tm"), "ie.xpt"))',
    'x <- read_sdtm("IE")',
    'x <- readRDS("ie.rds")',
    'x <- read.csv("ie.csv")',
    'x <- readr::read_csv("ie.csv")',
    'x <- data.table::fread("ie.csv")',
    'x <- readLines("ie.csv")',
    'x <- scan("ie.csv")',
    'load("ie.rda")',
    'x <- lapply(files, haven::read_xpt)',
    'reader <- read_xpt; x <- reader("ie.xpt")',
    'x <- do.call("read_xpt", list("ie.xpt"))',
    'x <- get(paste0("read", "_xpt"))("ie.xpt")',
    'x <- eval(parse(text = "1"))',
    'source("R/read_sdtm.R")',
    'source("R/tables/../read_sdtm.R")',
    'read_adam <- function(x) x'
  )
  for (program in programs) expect_false(is.null(reads_in(program)), info = program)
})

test_that("read_adam() opens data/adam/ only", {
  folder <- tempfile()
  dir.create(file.path(folder, "data", "adam"), recursive = TRUE)
  dir.create(file.path(folder, "data", "sdtm"))
  haven::write_xpt(data.frame(X = 1), file.path(folder, "data", "adam", "adsl.xpt"), name = "ADSL")
  haven::write_xpt(data.frame(X = 2), file.path(folder, "data", "sdtm", "ie.xpt"), name = "IE")
  old <- setwd(folder)
  on.exit({
    setwd(old)
    unlink(folder, recursive = TRUE)
  })

  expect_equal(as.numeric(read_adam("ADSL")$X), 1)
  for (name in c("IE", "../sdtm/ie", "data/sdtm/ie.xpt", "adsl.xpt", "")) {
    expect_error(read_adam(name), "Not an ADaM dataset name", info = name)
  }
  expect_error(read_adam(c("ADSL", "ADAE")), "Not an ADaM dataset name")
  expect_error(read_adam("ADAE"), "Missing ADaM dataset")
})
