# Table 14.3.1.2: treatment-emergent adverse events by system organ class and preferred term. Datasets: ADAE, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_3_1_2.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/adverse_events.R")

make_t_14_3_1_2 <- function(adae, adsl) {
  selected <- select_events(adae, adsl)
  events <- selected$events
  terms <- distinct(events, AEBODSYS, AEDECOD)
  if (anyDuplicated(terms$AEDECOD)) stop("A preferred term is in more than one system organ class")

  ard <- bind_rows(lapply(c("ANY", "AEBODSYS", "AEDECOD"), function(name) count_subjects(events, name, selected$subjects)))

  # From high to low by the number of subjects with FICT-001; ties in alphabetical order
  in_order <- function(variable, values) {
    n <- vapply(values, function(value) {
      pick(ard, "n", group1_level = arms[1], variable = variable, variable_level = value)
    }, numeric(1))
    values[order(-n, values, method = "radix")]
  }
  classes <- in_order("AEBODSYS", unique(as.vector(terms$AEBODSYS)))
  rows <- bind_rows(
    event_row(ard, "Any treatment-emergent adverse event", "ANY", "Y"),
    lapply(classes, function(class) {
      inside <- in_order("AEDECOD", as.vector(terms$AEDECOD[terms$AEBODSYS == class]))
      bind_rows(
        mutate(event_row(ard, class, "AEBODSYS", class), heading = TRUE),
        lapply(inside, function(term) event_row(ard, term, "AEDECOD", term, level = 1))
      )
    })
  )
  event_table(
    "14.3.1.2", "Treatment-emergent adverse events by system organ class and preferred term", ard, rows, selected$subjects,
    footnotes = "Coded with an invented dictionary. MedDRA is not used."
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_3_1_2(read_adam("ADAE"), read_adam("ADSL")))
