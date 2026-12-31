# scripts/compare_outputs.R ignores the creation date of the datasets, and finds any other difference
load_program("write_adam")
source(root_file("scripts", "compare_outputs.R"), local = TRUE)

# A copy of the datasets and tables, with ADEX changed and written again
make_copy <- function(change = identity) {
  copy <- tempfile("copy")
  for (folder in c("data/adam", "output/ard", "output/tables")) {
    dir.create(file.path(copy, folder), recursive = TRUE)
    file.copy(list.files(root_file(folder), full.names = TRUE), file.path(copy, folder))
  }
  path <- file.path(copy, "data", "adam", "adex.xpt")
  data <- change(haven::read_xpt(path))
  # haven keeps the details of the file here, and would write its old creation date again
  attr(data, "haven_meta") <- NULL
  upper <- file.path(copy, "ADEX.xpt")
  suppressMessages(xportr::xportr_write(data, upper, domain = "ADEX"))
  file.copy(upper, path, overwrite = TRUE)
  copy
}
difference <- function(copy, file) {
  result <- compare_folders(root_file(), copy)
  result$difference[result$file == file]
}

test_that("a dataset with the same content and another date is equal, and one that was not made again is reported", {
  copy <- make_copy()
  expect_equal(difference(copy, "data/adam/adex.xpt"), "")
  expect_match(difference(copy, "data/adam/adsl.xpt"), "not made again")
  expect_equal(difference(copy, "output/tables/t_14_2_1.html"), "")
})

test_that("a change in a value, a label, the order or the dataset label is reported", {
  changes <- list(
    values = function(x) { x$AVAL[1] <- x$AVAL[1] + 1e-9; x },
    variables = function(x) { attr(x$AVAL, "label") <- "Other"; x },
    values = function(x) { x[1:2, ] <- x[2:1, ]; x },
    label = function(x) { attr(x, "label") <- "Other"; x }
  )
  for (i in seq_along(changes)) {
    expect_equal(difference(make_copy(changes[[i]]), "data/adam/adex.xpt"), names(changes)[i])
  }
})

test_that("a change in a table and a missing file are reported", {
  copy <- make_copy()
  path <- file.path(copy, "output", "tables", "t_14_2_1.html")
  writeLines(sub("0.0114", "0.0115", readLines(path), fixed = TRUE), path)
  unlink(file.path(copy, "output", "ard", "t_14_1_1.csv"))
  expect_equal(difference(copy, "output/tables/t_14_2_1.html"), "text")
  expect_equal(difference(copy, "output/ard/t_14_1_1.csv"), "missing in the other folder")
  expect_error(compare_folders(root_file(), root_file()), "the same")

  # A file that neither copy has is also reported
  other <- make_copy()
  for (folder in c("spec", "R/tables")) {
    dir.create(file.path(other, folder), recursive = TRUE)
    file.copy(list.files(root_file(folder), full.names = TRUE), file.path(other, folder))
  }
  unlink(file.path(c(copy, other), "data", "adam", "adae.xpt"))
  result <- compare_folders(other, copy)
  expect_equal(result$difference[result$file == "data/adam/adae.xpt"], "missing in both folders")
})
