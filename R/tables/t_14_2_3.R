# Table 14.2.3: TNSS total and individual symptoms by visit. Datasets: ADTNSS, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_2_3.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/by_visit.R")

make_t_14_2_3 <- function(adtnss, adsl) {
  make_visit_table(
    filter(adtnss, FASFL == "Y"),
    arm = "TRTP", n = vapply(arms, function(arm) sum(adsl$FASFL == "Y" & adsl$TRT01P == arm), numeric(1)),
    digits = c(TNSSTOT = 0, TNSS01 = 0, TNSS02 = 0, TNSS03 = 0, TNSS04 = 0),
    number = "14.2.3", title = "TNSS total and individual symptoms by visit",
    footnotes = c(populations[["full"]], "Observed values. Early termination visits are not shown.", efficacy_note)
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_2_3(read_adam("ADTNSS"), read_adam("ADSL")))
