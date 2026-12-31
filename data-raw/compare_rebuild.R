# Compares data/sdtm/ with the SDTM rebuilt from the source commit, and writes docs/rebuild_check.csv.
# Run from the project folder: Rscript data-raw/compare_rebuild.R <rebuilt output/clean folder>
#
# Every XPT v5 file holds its creation date in four 16-byte fields of the header, so the SHA-256 of a rebuilt file
# always differs. This script compares the files byte by byte outside those four fields: equal bytes mean equal
# values, types, lengths, labels and record order. As a second check, it compares the data as read by haven.

# First byte (counted from 1) of each date field: created and modified, for the library and for the dataset.
date_fields <- c(145, 161, 465, 481)
date_pattern <- "^[0-9]{2}[A-Z]{3}[0-9]{2}:[0-9]{2}:[0-9]{2}:[0-9]{2}$"

read_bytes <- function(path) readBin(path, "raw", n = file.size(path))

without_dates <- function(bytes, path) {
  for (first in date_fields) {
    field <- first:(first + 15)
    if (!grepl(date_pattern, rawToChar(bytes[field]))) stop("No date where one is expected: ", path, ", byte ", first)
    bytes[field] <- as.raw(0x20)
  }
  bytes
}

# haven keeps the creation dates in the attribute "haven_meta"; its other fields are covered by the byte comparison.
read_data <- function(path) {
  data <- haven::read_xpt(path)
  attr(data, "haven_meta") <- NULL
  data
}

compare_files <- function(copy, rebuilt) {
  a <- without_dates(read_bytes(copy), copy)
  b <- without_dates(read_bytes(rebuilt), rebuilt)
  data <- read_data(copy)
  data.frame(
    file = basename(copy),
    records = nrow(data),
    same_size = length(a) == length(b),
    bytes_different = if (length(a) == length(b)) sum(a != b) else NA_integer_,
    same_data = identical(data, read_data(rebuilt))
  )
}

main <- function(rebuilt_folder, copy_folder = "data/sdtm", report = "docs/rebuild_check.csv") {
  copies <- list.files(copy_folder, pattern = "[.]xpt$")
  rebuilt <- list.files(rebuilt_folder, pattern = "[.]xpt$")
  if (length(copies) == 0 || !identical(copies, rebuilt)) stop("The two folders do not hold the same XPT files")
  result <- do.call(rbind, Map(compare_files, file.path(copy_folder, copies), file.path(rebuilt_folder, rebuilt)))
  rownames(result) <- NULL
  write.csv(result, report, row.names = FALSE, quote = FALSE)
  print(result)
  if (!all(result$same_size & result$bytes_different %in% 0 & result$same_data)) stop("The files differ")
  cat("All", nrow(result), "files are equal outside the creation dates.\n")
}

if (sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1) stop("Usage: Rscript data-raw/compare_rebuild.R <rebuilt output/clean folder>")
  main(path.expand(args[1]))
}
