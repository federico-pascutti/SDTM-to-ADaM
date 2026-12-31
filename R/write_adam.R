# Gives a dataset the attributes of spec/adam_spec.csv and its label of spec/adam_datasets.csv, and writes it as XPT version 5 in data/adam/.

read_spec <- function(dataset, path = "spec/adam_spec.csv") {
  spec <- read.csv(path, na.strings = "")
  spec <- spec[spec$dataset == dataset, ]
  if (nrow(spec) == 0) stop("Not in the specification: ", dataset)
  spec
}

read_dataset_labels <- function(path = "spec/adam_datasets.csv") read.csv(path)[c("dataset", "label")]

# Stops if the variables, types or lengths are not those of the specification
apply_spec <- function(data, dataset, spec = read_spec(dataset), dataset_labels = read_dataset_labels()) {
  missing <- setdiff(spec$variable, names(data))
  if (length(missing) > 0) stop(dataset, " does not have: ", paste(missing, collapse = ", "))

  data <- as.data.frame(data)[spec$variable]
  for (i in seq_len(nrow(spec))) {
    name <- spec$variable[i]
    is_date <- spec$format[i] %in% "DATE9."
    right_type <- if (spec$type[i] == "Char") {
      is.character(data[[name]])
    } else {
      is.numeric(data[[name]]) || inherits(data[[name]], "Date")
    }
    if (!right_type || is_date != inherits(data[[name]], "Date")) stop(dataset, ": wrong type in ", name)
    if (spec$type[i] == "Char" && any(nchar(data[[name]], "bytes") > spec$length[i], na.rm = TRUE)) {
      stop(dataset, ": text longer than the specification in ", name)
    }
    # Attributes of the SDTM source are not kept
    if (!is_date) data[[name]] <- as.vector(data[[name]])
  }

  metadata <- data.frame(
    dataset = dataset, variable = spec$variable, label = spec$label, type = ifelse(spec$type == "Char", "character", "numeric"),
    length = spec$length, format = ifelse(is.na(spec$format), "", spec$format), order = spec$order
  )
  data |>
    xportr::xportr_length(metadata, dataset, verbose = "stop") |>
    xportr::xportr_label(metadata, dataset, verbose = "stop") |>
    xportr::xportr_format(metadata, dataset, verbose = "stop") |>
    xportr::xportr_df_label(dataset_labels, dataset)
}

write_adam <- function(data, dataset, folder = "data/adam") {
  data <- apply_spec(data, dataset)
  dir.create(folder, showWarnings = FALSE, recursive = TRUE)
  path <- file.path(folder, paste0(tolower(dataset), ".xpt"))
  # xportr takes the name inside the XPT from the file name: written as ADSL.xpt, then copied as adsl.xpt
  upper <- file.path(tempdir(), paste0(dataset, ".xpt"))
  on.exit(unlink(upper))
  xportr::xportr_write(data, upper, domain = dataset, strict_checks = TRUE)
  if (!file.copy(upper, path, overwrite = TRUE)) stop("Could not write ", path)
  message(path, ": ", nrow(data), " records, ", ncol(data), " variables")
  invisible(data)
}
