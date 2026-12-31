# Checks the files of data/adam/ against spec/ with xportr, and writes qc/adam_conformance.csv.
# These are not the CDISC ADaM conformance rules and not a validation: see docs/adam_conformance.md.
# Run from the root of the repository: Rscript qc/check_conformance.R. Fails if there is any finding.

# TRUE if xportr runs without an error, a warning or a message about the dataset
passes <- function(code) {
  tryCatch({
    suppressMessages(code)
    TRUE
  }, error = function(e) {
    message(conditionMessage(e))
    FALSE
  }, warning = function(w) {
    message(conditionMessage(w))
    FALSE
  })
}

check_dataset <- function(data, lengths, dataset, spec = read_spec(dataset), dataset_labels = read_dataset_labels()) {
  metadata <- data.frame(
    dataset = dataset, variable = spec$variable, label = spec$label, type = ifelse(spec$type == "Char", "character", "numeric"),
    length = spec$length, format = ifelse(is.na(spec$format), "", spec$format), order = spec$order
  )
  formats <- vapply(data, function(x) {
    file <- attr(x, "haven_meta")
    if (is.null(file) || is.null(file@format)) "" else file@format
  }, character(1))
  label_of <- function(x) attr(x, "label", exact = TRUE)
  # xportr writes the attributes of the specification: the file is right if they are the ones that it already has
  labelled <- function() xportr::xportr_label(data, metadata, dataset, verbose = "stop")
  data.frame(dataset = dataset, check = c(
    "XPT version 5 limits for names, labels, formats and text length (xpt_validate)",
    "Same variables as the specification, in the same order (xportr_order)",
    "Types (xportr_type)", "Variable labels (xportr_label)", "Stored lengths (specification)", "Date formats (specification)",
    "Dataset label (xportr_df_label)"
  ), result = ifelse(c(
    length(xportr::xpt_validate(data)) == 0,
    setequal(names(data), spec$variable) &&
      identical(names(xportr::xportr_order(data, metadata, dataset, verbose = "none")), names(data)),
    passes(xportr::xportr_type(data, metadata, dataset, verbose = "stop")),
    passes(labelled()) && identical(lapply(labelled(), label_of), lapply(data, label_of)),
    identical(unname(lengths), as.integer(spec$length)),
    identical(unname(formats), metadata$format),
    identical(label_of(xportr::xportr_df_label(data, dataset_labels, dataset)), label_of(data))
  ), "pass", "FAIL"))
}

if (sys.nframe() == 0L) {
  for (file in c("read_adam", "write_adam", "stored_lengths")) source(file.path("R", paste0(file, ".R")))
  result <- do.call(rbind, lapply(read_dataset_labels()$dataset, function(dataset) {
    check_dataset(read_adam(dataset), stored_lengths(file.path("data", "adam", paste0(tolower(dataset), ".xpt"))), dataset)
  }))
  write.csv(result, "qc/adam_conformance.csv", row.names = FALSE)
  writeLines(paste(format(result$dataset), format(result$check), result$result))
  if (any(result$result != "pass")) quit(status = 1)
}
