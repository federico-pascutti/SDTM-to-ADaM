root <- test_path("..", "..")
source(file.path(root, "data-raw", "compare_rebuild.R"), local = TRUE)
original <- file.path(root, "data", "sdtm", "dm.xpt")

# Writes a copy of dm.xpt with the given text at the given byte.
changed_copy <- function(first, text) {
  bytes <- readBin(original, "raw", n = file.size(original))
  bytes[first:(first + nchar(text) - 1)] <- charToRaw(text)
  path <- tempfile(fileext = ".xpt")
  writeBin(bytes, path)
  path
}

test_that("files that differ only in their creation dates are equal", {
  path <- changed_copy(145, "01JAN27:10:20:30")
  result <- compare_files(original, path)
  expect_false(identical(tools::sha256sum(original)[[1]], tools::sha256sum(path)[[1]]))
  expect_equal(result$bytes_different, 0)
  expect_true(result$same_data)
})

test_that("a changed value is detected", {
  bytes <- readBin(original, "raw", n = file.size(original))
  first <- grepRaw("2025-", bytes, fixed = TRUE)
  result <- compare_files(original, changed_copy(first, "2024-"))
  expect_equal(result$bytes_different, 1)
  expect_false(result$same_data)
})

test_that("a changed dataset label is detected", {
  result <- compare_files(original, changed_copy(513, "demographics"))
  expect_equal(result$bytes_different, 1)
  expect_false(result$same_data)
})

test_that("the saved report covers every input file and shows no difference", {
  report <- read.csv(file.path(root, "docs", "rebuild_check.csv"))
  manifest <- read.csv(file.path(root, "data", "sdtm", "MANIFEST.csv"))
  expect_setequal(report$file, manifest$file)
  expect_equal(report$records[match(manifest$file, report$file)], manifest$records)
  expect_true(all(report$same_size & report$same_data & report$bytes_different == 0))
})
