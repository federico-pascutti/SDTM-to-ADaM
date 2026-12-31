# Used by the tests of the ADaM datasets
root_file <- function(...) normalizePath(testthat::test_path("..", "..", ...), mustWork = FALSE)

load_program <- function(name, envir = parent.frame()) source(root_file("R", paste0(name, ".R")), local = envir)

sdtm <- local({
  reader <- new.env()
  source(root_file("R", "read_sdtm.R"), local = reader)
  function(dataset) as.data.frame(reader$read_sdtm(dataset, root_file("data", "sdtm")))
})

# Plain values: without labels and other attributes of the file, with blank text as in the file
adam <- function(dataset) {
  data <- as.data.frame(haven::read_xpt(root_file("data", "adam", paste0(tolower(dataset), ".xpt"))))
  data[] <- lapply(data, function(x) if (inherits(x, "Date")) as.Date(as.vector(x), origin = "1970-01-01") else as.vector(x))
  attributes(data) <- attributes(data)[c("names", "row.names", "class")]
  data
}

plain <- function(data) {
  data <- as.data.frame(data)
  data[] <- lapply(data, function(x) {
    if (inherits(x, "Date")) return(as.Date(as.vector(x), origin = "1970-01-01"))
    x <- as.vector(x)
    if (is.character(x)) x[is.na(x)] <- ""
    x
  })
  attributes(data) <- attributes(data)[c("names", "row.names", "class")]
  row.names(data) <- NULL
  data
}

# Lengths stored in the variable descriptors (NAMESTR, 140 bytes each) of an XPT version 5 file.
# haven gives the width of the format for dates, not the stored length.
stored_lengths <- function(path) {
  bytes <- readBin(path, "raw", file.size(path))
  marker <- charToRaw("HEADER RECORD*******NAMESTR")
  # Headers are in records of 80 bytes
  starts <- seq(1, length(bytes) - 80, by = 80)
  start <- starts[vapply(starts, function(s) identical(bytes[s + seq_along(marker) - 1], marker), logical(1))][1]
  n <- as.integer(rawToChar(bytes[start + 54:57]))
  first <- start + 80 + 140 * (seq_len(n) - 1)
  lengths <- vapply(first, function(s) readBin(bytes[s + 4:5], "integer", size = 2, endian = "big"), integer(1))
  names(lengths) <- vapply(first, function(s) trimws(rawToChar(bytes[s + 8:15])), character(1))
  lengths
}
