root <- test_path("..", "..")
source(file.path(root, "R", "read_sdtm.R"), local = TRUE)
folder <- file.path(root, "data", "sdtm")

copy_to_temp <- function(files) {
  temp <- tempfile("sdtm-")
  dir.create(temp)
  file.copy(file.path(folder, files), temp)
  temp
}

test_that("the folder holds the 11 datasets of the manifest and nothing else", {
  manifest <- read.csv(file.path(folder, "MANIFEST.csv"))
  expect_setequal(list.files(folder), c(manifest$file, "MANIFEST.csv"))
  expect_equal(nrow(manifest), 11)
  expect_equal(unique(manifest$source_commit), "a498ecb35492a9f38e2fea74ba38cc28419cea54")
})

test_that("every dataset passes its SHA-256 check and belongs to the study", {
  for (dataset in read.csv(file.path(folder, "MANIFEST.csv"))$dataset) {
    data <- read_sdtm(dataset, folder)
    expect_equal(unique(data$DOMAIN), dataset)
    expect_equal(unique(data$STUDYID), "FICT-RHI-201")
  }
})

test_that("record counts are those of the clean study", {
  expected <- c(DM = 64, AE = 89, EX = 180, QS = 1220, VS = 1104, DA = 360)
  for (dataset in names(expected)) expect_equal(nrow(read_sdtm(dataset, folder)), expected[[dataset]])
})

test_that("one changed byte in an input file stops the program", {
  temp <- copy_to_temp(c("dm.xpt", "MANIFEST.csv"))
  path <- file.path(temp, "dm.xpt")
  bytes <- readBin(path, "raw", n = file.size(path))
  bytes[length(bytes) - 1000] <- xor(bytes[length(bytes) - 1000], as.raw(1))
  writeBin(bytes, path)
  expect_error(read_sdtm("DM", temp), "SHA-256 differs")
})

test_that("a missing file or an unknown dataset stops the program", {
  temp <- copy_to_temp("MANIFEST.csv")
  expect_error(read_sdtm("DM", temp), "Missing input file")
  expect_error(read_sdtm("LB", folder), "Not in MANIFEST.csv")
})
