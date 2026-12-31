# Table 14.1.3: exposure and compliance. Datasets: ADEX, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_1_3.R
source("R/read_adam.R")
source("R/tables/helpers.R")

make_t_14_1_3 <- function(adex, adsl) {
  ard <- describe(filter(adex, SAFFL == "Y"), c("TRTA", "PARAMCD"), "AVAL")

  digits <- c(TRTDUR = 0, TABTAKEN = 0, COMPL = 1)
  parameters <- distinct(adex, PARAMCD, PARAM, PARAMN) |> arrange(PARAMN)
  rows <- bind_rows(lapply(parameters$PARAMCD, function(code) {
    cells <- lapply(arms, function(arm) statistic_cells(ard, digits[[code]], group1_level = arm, group2_level = code))
    bind_rows(
      heading_row(as.vector(parameters$PARAM[parameters$PARAMCD == code]), c("active", "placebo")),
      table_rows(statistic_labels, active = cells[[1]], placebo = cells[[2]], level = 1)
    )
  }))

  n <- vapply(arms, function(arm) sum(adsl$SAFFL == "Y" & adsl$TRT01A == arm), numeric(1))
  list(
    number = "14.1.3", title = "Exposure and compliance", ard = ard, rows = rows,
    columns = c(active = arm_label(arms[1], n[[1]]), placebo = arm_label(arms[2], n[[2]])),
    footnotes = c(
      populations[["safety"]],
      "Compliance = 100 x tablets taken / expected tablets (days of double-blind treatment x 1 tablet per day).",
      simulated_note
    )
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_1_3(read_adam("ADEX"), read_adam("ADSL")))
