# Reads one ADaM dataset. This is the only function that table programs use to read data (SAP 3.1).
# It takes a dataset name, not a path, and it opens files in data/adam/ only.
# Run from the root of the repository. Blank text is returned as it is in the file ("").

read_adam <- function(dataset) {
  valid <- is.character(dataset) && length(dataset) == 1 && grepl("^AD[A-Z0-9]{1,6}$", toupper(dataset))
  if (!valid) stop("Not an ADaM dataset name: ", paste(dataset, collapse = ", "))

  path <- file.path("data", "adam", paste0(tolower(dataset), ".xpt"))
  if (!file.exists(path)) stop("Missing ADaM dataset: ", path)
  haven::read_xpt(path)
}
