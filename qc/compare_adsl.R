# Compares data/adam/adsl.xpt with the second programming of ADSL (qc/qc_adsl.R), with diffdf.
# Compares keys, records, variables, types, values, labels and date formats. The report is in qc/adsl_diffdf.txt.
# Run from the root of the repository: Rscript qc/compare_adsl.R. Fails if there is any difference.

compare_adsl <- function(main, second, file = NULL) {
  # haven keeps the details of the file in "haven_meta": creation date, width and format. A data frame made in R does not have
  # it, so it is removed, but the format is kept as "format.sas" to be compared (without the final dot)
  main <- as.data.frame(main)
  attr(main, "haven_meta") <- NULL
  main[] <- lapply(main, function(x) {
    meta <- attr(x, "haven_meta")
    if (!is.null(meta) && !is.null(meta@format)) attr(x, "format.sas") <- sub("[.]$", "", meta@format)
    attr(x, "haven_meta") <- NULL
    x
  })
  if (!identical(names(main), names(second))) warning("The variables or their order differ")
  # A fixed absolute tolerance: only the rounding error of the arithmetic is accepted
  diffdf::diffdf(
    base = main, compare = second, keys = "USUBJID", file = file,
    strict_numeric = TRUE, strict_factor = TRUE, tolerance = 1e-10, suppress_warnings = TRUE
  )
}

if (sys.nframe() == 0L) {
  source("R/read_adam.R")
  second <- new.env()
  source("qc/qc_adsl.R", local = second)
  main <- read_adam("ADSL")
  unlink("qc/adsl_diffdf.txt")
  result <- compare_adsl(main, second$qc_adsl)
  same_order <- identical(names(main), names(second$qc_adsl)) && identical(as.vector(main$USUBJID), as.vector(second$qc_adsl$USUBJID))

  report <- c(
    "Comparison of ADSL: data/adam/adsl.xpt (base) and qc/qc_adsl.R (compare)",
    paste("diffdf", packageVersion("diffdf"), "| key: USUBJID | tolerance for numbers: 1e-10"),
    paste("Records:", nrow(main), "and", nrow(second$qc_adsl), "| variables:", ncol(main), "and", ncol(second$qc_adsl)),
    paste("Same order of variables and records:", if (same_order) "yes" else "NO"),
    "",
    capture.output(print(result))
  )
  writeLines(report, "qc/adsl_diffdf.txt")
  writeLines(report)
  if (diffdf::diffdf_has_issues(result) || !same_order) quit(status = 1)
}
