# Compares the ADaM datasets and the tables of this folder with those of another copy of the project.
# Run from the project folder: Rscript scripts/compare_outputs.R <other copy>. Fails if there is any difference.
#
# An XPT file holds its creation date, so its bytes, and git status, change each time it is made. The datasets are
# compared by content: records, order, values, types, labels, formats, stored lengths and the name of the dataset.
# The tables hold no date: their text must be equal, and nothing shows if a table was not made again. In a new clone,
# delete data/adam/ and output/ before run_all.R, so that every file is new.

# Everything that the file holds, except the dates
read_content <- function(path) {
  data <- haven::read_xpt(path)
  file <- attr(data, "haven_meta")
  list(
    name = file@table_name, label = attr(data, "label"), version = file@xpt_version,
    variables = data.frame(
      name = names(data),
      type = vapply(data, function(x) class(x)[1], character(1)),
      label = vapply(data, function(x) paste(attr(x, "label")), character(1)),
      format = vapply(data, function(x) paste(c(attr(x, "haven_meta")@format, ""), collapse = ""), character(1)),
      length = stored_lengths(path)
    ),
    values = lapply(data, as.vector)
  )
}

# Fields of 16 bytes in the header, from byte 145: the date and time at which the file was made
creation_date <- function(path) rawToChar(readBin(path, "raw", 160)[145:160])

compare_datasets <- function(new, old) {
  a <- read_content(new)
  b <- read_content(old)
  equal <- vapply(names(a), function(part) identical(a[[part]], b[[part]]), logical(1))
  different <- names(a)[!equal]
  # Without this, a file that was never made again would pass
  if (creation_date(new) == creation_date(old)) different <- c(different, "same creation date: the dataset was not made again")
  paste(different, collapse = ", ")
}

compare_text <- function(new, old) if (identical(readLines(new, warn = FALSE), readLines(old, warn = FALSE))) "" else "text"

# The files that the project makes: a dataset for each row of the specification, and three files for each table program
expected_files <- function(root) {
  datasets <- tolower(read.csv(file.path(root, "spec", "adam_datasets.csv"))$dataset)
  tables <- sub("[.]R$", "", list.files(file.path(root, "R", "tables"), pattern = "^t_.*[.]R$"))
  if (length(datasets) == 0 || length(tables) == 0) stop("No datasets or no tables to compare")
  c(
    file.path("data/adam", paste0(datasets, ".xpt")), file.path("output/ard", paste0(tables, ".csv")),
    file.path("output/tables", paste0(rep(tables, each = 2), c(".html", ".rtf")))
  )
}

compare_folders <- function(new, old) {
  if (normalizePath(new) == normalizePath(old, mustWork = TRUE)) stop("The two folders are the same")
  files <- function(root) {
    sort(unlist(lapply(c("data/adam", "output/ard", "output/tables"), function(folder) {
      file.path(folder, list.files(file.path(root, folder)))
    })))
  }
  names_new <- files(new)
  names_old <- files(old)
  all_names <- sort(unique(c(expected_files(new), names_new, names_old)))
  difference <- vapply(all_names, function(name) {
    if (!name %in% c(names_new, names_old)) return("missing in both folders")
    if (!name %in% names_new) return("missing in this folder")
    if (!name %in% names_old) return("missing in the other folder")
    compare <- if (grepl("[.]xpt$", name)) compare_datasets else compare_text
    compare(file.path(new, name), file.path(old, name))
  }, character(1))
  data.frame(file = all_names, difference = unname(difference))
}

if (sys.nframe() == 0L) {
  source("R/stored_lengths.R")
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 1) stop("Usage: Rscript scripts/compare_outputs.R <other copy of the project>")
  result <- compare_folders(".", path.expand(args))
  writeLines(paste0(format(result$file), "  ", ifelse(result$difference == "", "equal", paste("DIFFERENT:", result$difference))))
  different <- sum(result$difference != "")
  cat(nrow(result), "files compared,", different, "different\n")
  if (different > 0) quit(status = 1)
}
