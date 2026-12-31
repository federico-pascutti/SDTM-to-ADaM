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
