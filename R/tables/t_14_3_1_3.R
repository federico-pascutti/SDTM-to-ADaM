# Table 14.3.1.3: treatment-emergent adverse events by maximum severity and by relationship. Datasets: ADAE, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_3_1_3.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/adverse_events.R")

make_t_14_3_1_3 <- function(adae, adsl) {
  selected <- select_events(adae, adsl)
  # One record per subject: the highest severity, and related if at least one event is related
  subjects <- selected$events |>
    group_by(USUBJID, TRTA, ANY) |>
    summarise(
      MAXSEV = factor(max(ASEVN), 1:3, c("Mild", "Moderate", "Severe")),
      RELATION = factor(if_else(any(AEREL == "RELATED"), "Related", "Not related"), c("Related", "Not related")),
      .groups = "drop"
    )
  ard <- tabulate_levels(subjects, c("ANY", "MAXSEV", "RELATION"), denominator = selected$subjects, by = "TRTA")

  rows <- bind_rows(
    event_row(ard, "Any treatment-emergent adverse event", "ANY", "Y"),
    heading_row("Maximum severity", c("active", "placebo")),
    lapply(levels(subjects$MAXSEV), function(value) event_row(ard, value, "MAXSEV", value, level = 1)),
    heading_row("Relationship to study drug", c("active", "placebo")),
    lapply(levels(subjects$RELATION), function(value) event_row(ard, value, "RELATION", value, level = 1))
  )
  event_table(
    "14.3.1.3", "Treatment-emergent adverse events by maximum severity and by relationship", ard, rows, selected$subjects,
    footnotes = "Each subject is counted once, at the highest severity. A subject with at least one related event is counted as related."
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_3_1_3(read_adam("ADAE"), read_adam("ADSL")))
