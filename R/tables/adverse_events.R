# Shared by the tables of adverse events, 14.3.1.x (SAP 8.3).

# Treatment-emergent events of the safety population, and the subjects of ADSL as denominator
select_events <- function(adae, adsl) {
  list(
    events = adae |>
      filter(SAFFL == "Y", TRTEMFL == "Y") |>
      mutate(TRTA = factor(as.vector(TRTA), arms), ANY = "Y"),
    subjects = adsl |>
      filter(SAFFL == "Y") |>
      mutate(TRTA = factor(as.vector(TRT01A), arms))
  )
}

event_row <- function(ard, label, variable, value, level = 0) {
  cells <- vapply(arms, function(arm) {
    n_percent(ard, group1_level = arm, variable = variable, variable_level = value)
  }, character(1))
  table_rows(label, active = cells[[1]], placebo = cells[[2]], level = level)
}

event_table <- function(number, title, ard, rows, subjects, footnotes = character(), cells_note = "Cells: subjects, n (%).") {
  n <- vapply(arms, function(arm) sum(subjects$TRTA == arm), numeric(1))
  list(
    number = number, title = title, ard = ard, rows = rows,
    columns = c(active = arm_label(arms[1], n[[1]]), placebo = arm_label(arms[2], n[[2]])),
    footnotes = c(populations[["safety"]], cells_note, teae_note, footnotes, simulated_note)
  )
}
