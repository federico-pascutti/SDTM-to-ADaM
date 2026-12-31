# Table 14.1.2: demographic and baseline characteristics. Dataset: ADSL.
# Run from the root of the repository: Rscript R/tables/t_14_1_2.R
source("R/read_adam.R")
source("R/tables/helpers.R")

make_t_14_1_2 <- function(adsl) {
  subjects <- filter(adsl, FASFL == "Y")
  subjects <- bind_rows(subjects, mutate(subjects, TRT01P = "Total")) |>
    mutate(TRT01P = factor(TRT01P, c(arms, "Total")))

  # Decimals of the collected value (SAP 11)
  before <- list(AGE = c("Age (years)", 0))
  after <- list(
    HEIGHTBL = c("Height (cm)", 0), WEIGHTBL = c("Weight (kg)", 1),
    BMIBL = c("Body mass index (kg/m\u00b2)", 1), TNSSBL = c("Baseline TNSS (0-12)", 0)
  )
  # Labels of the coded values, in the order of the table. Only the values in the data are shown
  categories <- list(
    SEX = list("Sex, n (%)", c(M = "Male", F = "Female")),
    RACE = list("Race, n (%)", c(
      "AMERICAN INDIAN OR ALASKA NATIVE" = "American Indian or Alaska Native", ASIAN = "Asian",
      "BLACK OR AFRICAN AMERICAN" = "Black or African American",
      "NATIVE HAWAIIAN OR OTHER PACIFIC ISLANDER" = "Native Hawaiian or other Pacific Islander",
      WHITE = "White", "NOT REPORTED" = "Not reported", OTHER = "Other", UNKNOWN = "Unknown"
    )),
    ETHNIC = list("Ethnicity, n (%)", c(
      "HISPANIC OR LATINO" = "Hispanic or Latino", "NOT HISPANIC OR LATINO" = "Not Hispanic or Latino",
      "NOT REPORTED" = "Not reported", UNKNOWN = "Unknown"
    )),
    COUNTRY = list("Country, n (%)", c(ARG = "Argentina", CHL = "Chile", MEX = "Mexico"))
  )

  ard <- bind_rows(
    describe(subjects, "TRT01P", c(names(before), names(after))),
    tabulate_levels(subjects, names(categories), denominator = subjects, by = "TRT01P")
  )

  columns <- c("active", "placebo", "total")
  continuous <- function(variable, label, digits) {
    cells <- lapply(c(arms, "Total"), function(arm) statistic_cells(ard, digits, group1_level = arm, variable = variable))
    bind_rows(
      heading_row(label, columns),
      table_rows(statistic_labels, active = cells[[1]], placebo = cells[[2]], total = cells[[3]], level = 1)
    )
  }
  categorical <- function(variable, label, values) {
    present <- unique(as.vector(subjects[[variable]]))
    if (!all(present %in% names(values))) stop("Value without a label in ", variable)
    values <- values[names(values) %in% present]
    cells <- lapply(c(arms, "Total"), function(arm) {
      vapply(names(values), function(value) {
        n_percent(ard, group1_level = arm, variable = variable, variable_level = value)
      }, character(1), USE.NAMES = FALSE)
    })
    bind_rows(
      heading_row(label, columns),
      table_rows(unname(values), active = cells[[1]], placebo = cells[[2]], total = cells[[3]], level = 1)
    )
  }
  continuous_rows <- function(items) {
    lapply(names(items), function(name) continuous(name, items[[name]][1], as.numeric(items[[name]][2])))
  }

  rows <- bind_rows(
    continuous_rows(before),
    lapply(names(categories), function(name) categorical(name, categories[[name]][[1]], categories[[name]][[2]])),
    continuous_rows(after)
  )
  n <- vapply(c(arms, "Total"), function(arm) sum(subjects$TRT01P == arm), numeric(1))
  list(
    number = "14.1.2", title = "Demographic and baseline characteristics", ard = ard, rows = rows,
    columns = c(active = arm_label(arms[1], n[[1]]), placebo = arm_label(arms[2], n[[2]]), total = arm_label("Total", n[[3]])),
    footnotes = c(populations[["full"]], simulated_note)
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_1_2(read_adam("ADSL")))
