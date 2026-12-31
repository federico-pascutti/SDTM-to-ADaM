# Table 14.3.1.1: overview of treatment-emergent adverse events. Datasets: ADAE, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_3_1_1.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/adverse_events.R")

make_t_14_3_1_1 <- function(adae, adsl) {
  selected <- select_events(adae, adsl)
  # Yes and No for each condition, so that a condition without events gives 0 subjects
  yes_no <- function(condition) factor(if_else(condition, "Y", "N"), c("Y", "N"))
  events <- selected$events |>
    mutate(
      SERIOUS = yes_no(AESER == "Y"),
      RELATED = yes_no(AEREL == "RELATED"),
      WITHDRAWN = yes_no(AEACN == "DRUG WITHDRAWN")
    )

  event_count <- count(events, TRTA, .drop = FALSE)
  ard <- bind_rows(
    data.frame(
      group1 = "TRTA", group1_level = as.character(event_count$TRTA), variable = "EVENTS", context = "count",
      stat_name = "n", stat = as.numeric(event_count$n)
    ),
    lapply(c("ANY", "SERIOUS", "RELATED", "WITHDRAWN"), function(name) count_subjects(events, name, selected$subjects))
  )

  counts <- vapply(arms, function(arm) number(pick(ard, "n", group1_level = arm, variable = "EVENTS"), 0), character(1))
  rows <- bind_rows(
    table_rows("Number of events", active = counts[[1]], placebo = counts[[2]]),
    event_row(ard, "Any treatment-emergent adverse event", "ANY", "Y"),
    event_row(ard, "Serious", "SERIOUS", "Y", level = 1),
    event_row(ard, "Related to study drug", "RELATED", "Y", level = 1),
    event_row(ard, "Leading to withdrawal of study drug", "WITHDRAWN", "Y", level = 1)
  )
  event_table(
    "14.3.1.1", "Overview of treatment-emergent adverse events", ard, rows, selected$subjects,
    cells_note = "Cells: subjects, n (%), except the number of events."
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_3_1_1(read_adam("ADAE"), read_adam("ADSL")))
