# Table 14.3.5: vital signs by visit. Datasets: ADVS, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_3_5.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/by_visit.R")

make_t_14_3_5 <- function(advs, adsl) {
  make_visit_table(
    filter(advs, SAFFL == "Y"),
    arm = "TRTA", n = vapply(arms, function(arm) sum(adsl$SAFFL == "Y" & adsl$TRT01A == arm), numeric(1)),
    digits = c(SYSBP = 0, DIABP = 0, PULSE = 0, TEMP = 1),
    number = "14.3.5", title = "Vital signs by visit",
    footnotes = c(populations[["safety"]], "Observed values. Early termination visits are not shown.", simulated_note)
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_3_5(read_adam("ADVS"), read_adam("ADSL")))
