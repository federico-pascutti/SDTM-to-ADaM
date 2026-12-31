# Table 14.2.2: Sensitivity analysis: early termination value for missing Week 4. Datasets: ADTNSS, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_2_2.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/ancova.R")

make_t_14_2_2 <- function(adtnss, adsl) {
  make_ancova_table(
    adtnss, adsl,
    flag = "ANL02FL", number = "14.2.2", title = "Sensitivity analysis: early termination value for missing Week 4",
    footnotes = c(
      "For subjects without a Week 4 visit, the value of the early termination visit is used (LOCF).",
      "ANCOVA with treatment, baseline TNSS and site. Adjusted means give each site the same weight."
    )
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_2_2(read_adam("ADTNSS"), read_adam("ADSL")))
