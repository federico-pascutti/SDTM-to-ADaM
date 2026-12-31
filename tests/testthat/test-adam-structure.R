# Every file of data/adam/ against spec/adam_spec.csv
spec <- read.csv(root_file("spec", "adam_spec.csv"), na.strings = "")
files <- list.files(root_file("data", "adam"), pattern = "[.]xpt$", full.names = TRUE)
labels <- read.csv(root_file("spec", "adam_datasets.csv"))
keys <- list(
  ADSL = c("STUDYID", "USUBJID"),
  ADTNSS = c("STUDYID", "USUBJID", "PARAMCD", "AVISITN", "DTYPE"),
  ADVS = c("STUDYID", "USUBJID", "PARAMCD", "AVISITN"),
  ADAE = c("STUDYID", "USUBJID", "AESEQ"),
  ADEX = c("STUDYID", "USUBJID", "PARAMCD")
)
records <- c(ADSL = 64, ADTNSS = 1205, ADVS = 956, ADAE = 89, ADEX = 180)

test_that("there is at least one dataset, and each one is in the specification", {
  expect_gt(length(files), 0)
  expect_true(all(toupper(sub("[.]xpt$", "", basename(files))) %in% spec$dataset))
})

for (file in files) {
  dataset <- toupper(sub("[.]xpt$", "", basename(file)))
  rows <- spec[spec$dataset == dataset, ]
  data <- haven::read_xpt(file)

  test_that(paste(dataset, "has the variables, labels, types, lengths and formats of the specification"), {
    expect_equal(names(data), rows$variable)
    expect_equal(stored_lengths(file), setNames(rows$length, rows$variable))
    for (i in seq_len(nrow(rows))) {
      name <- rows$variable[i]
      x <- data[[name]]
      expect_equal(attr(x, "label"), rows$label[i], info = name)
      expect_equal(is.character(x), rows$type[i] == "Char", info = name)
      expect_equal(inherits(x, "Date"), rows$format[i] %in% "DATE9.", info = name)
      if (is.character(x)) expect_false(any(grepl("[^ -~]", x)), info = name)
    }
    expect_equal(attr(data, "haven_meta")@table_name, dataset)
    expect_equal(attr(data, "label"), labels$label[labels$dataset == dataset])
    expect_equal(attr(data, "haven_meta")@xpt_version, 5L)
  })

  test_that(paste(dataset, "has the records and the unique keys of SAP 9"), {
    expect_equal(nrow(data), records[[dataset]])
    expect_equal(anyDuplicated(as.data.frame(data)[keys[[dataset]]]), 0)
  })

  if (dataset != "ADSL") test_that(paste(dataset, "has the values of ADSL in the variables copied from it"), {
    adsl <- adam("ADSL")
    values <- adam(dataset)
    copied <- rows[grepl("^ADSL[.][A-Z0-9]+$", rows$source) & rows$origin == "Predecessor", ]
    for (i in seq_len(nrow(copied))) {
      from <- sub("^ADSL[.]", "", copied$source[i])
      expect_equal(values[[copied$variable[i]]], adsl[[from]][match(values$USUBJID, adsl$USUBJID)], info = copied$variable[i])
    }
  })
}
