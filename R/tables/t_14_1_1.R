# Table 14.1.1: subject disposition. Dataset: ADSL.
# Run from the root of the repository: Rscript R/tables/t_14_1_1.R
source("R/read_adam.R")
source("R/tables/helpers.R")

make_t_14_1_1 <- function(adsl) {
  adsl <- mutate(adsl, across(where(is.character), ~ na_if(as.vector(.x), "")))
  randomized <- filter(adsl, FASFL == "Y")
  with_total <- bind_rows(randomized, mutate(randomized, TRT01P = "Total")) |>
    mutate(TRT01P = factor(TRT01P, c(arms, "Total")))

  # Screen failures: percentage of the screened subjects. All other rows: of the randomized subjects
  failures <- filter(adsl, ARMNRS == "SCREEN FAILURE")
  ard <- bind_rows(
    tabulate_levels(failures, c("ARMNRS", "SCRFREAS"), denominator = adsl),
    tabulate_levels(with_total, c("FASFL", "SAFFL", "EOSSTT", "DCSREAS"), denominator = with_total, by = "TRT01P")
  )

  total_only <- function(label, cell, level = 0) table_rows(label, active = "", placebo = "", total = cell, level = level)
  by_arm <- function(label, variable, value, level = 0, percent = TRUE) {
    cells <- vapply(c(arms, "Total"), function(arm) {
      if (percent) return(n_percent(ard, group1_level = arm, variable = variable, variable_level = value))
      number(pick(ard, "n", group1_level = arm, variable = variable, variable_level = value), 0)
    }, character(1))
    table_rows(label, active = cells[[1]], placebo = cells[[2]], total = cells[[3]], level = level)
  }
  reason_labels <- c("ADVERSE EVENT" = "Adverse event", "WITHDRAWAL BY SUBJECT" = "Withdrawal by subject")
  reasons <- sort(unique(randomized$DCSREAS))
  if (!all(reasons %in% names(reason_labels))) stop("Reason for discontinuation without a label")

  rows <- bind_rows(
    total_only("Screened", number(pick(ard, "N", variable = "ARMNRS", variable_level = "SCREEN FAILURE"), 0)),
    total_only("Screen failures, n (%)", n_percent(ard, variable = "ARMNRS", variable_level = "SCREEN FAILURE")),
    lapply(sort(unique(failures$SCRFREAS)), function(reason) {
      total_only(reason, n_percent(ard, variable = "SCRFREAS", variable_level = reason), level = 1)
    }),
    by_arm("Randomized", "FASFL", "Y", percent = FALSE),
    by_arm("Treated, n (%)", "SAFFL", "Y"),
    by_arm("Completed the study, n (%)", "EOSSTT", "COMPLETED"),
    by_arm("Discontinued the study, n (%)", "EOSSTT", "DISCONTINUED"),
    lapply(reasons, function(reason) by_arm(reason_labels[[reason]], "DCSREAS", reason, level = 1))
  )

  n <- vapply(arms, function(arm) pick(ard, "n", group1_level = arm, variable = "FASFL", variable_level = "Y"), numeric(1))
  list(
    number = "14.1.1", title = "Subject disposition", ard = ard, rows = rows,
    columns = c(active = arm_label(arms[1], n[[1]]), placebo = arm_label(arms[2], n[[2]]), total = "Total"),
    footnotes = c(
      populations[["screened"]],
      "Percentages: screen failures, of the screened subjects; all other rows, of the randomized subjects.",
      simulated_note
    )
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_1_1(read_adam("ADSL")))
