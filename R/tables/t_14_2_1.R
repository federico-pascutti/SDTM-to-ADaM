# Table 14.2.1: Change from baseline in TNSS at Week 4: ANCOVA. Datasets: ADTNSS, and ADSL for N.
# Run from the root of the repository: Rscript R/tables/t_14_2_1.R
source("R/read_adam.R")
source("R/tables/helpers.R")
source("R/tables/ancova.R")

make_t_14_2_1 <- function(adtnss, adsl) {
  make_ancova_table(
    adtnss, adsl,
    flag = "ANL01FL", number = "14.2.1", title = "Change from baseline in TNSS at Week 4: ANCOVA",
    footnotes = "ANCOVA with treatment, baseline TNSS and site. Adjusted means give each site the same weight. Observed Week 4 values only."
  )
}

if (sys.nframe() == 0L) save_table(make_t_14_2_1(read_adam("ADTNSS"), read_adam("ADSL")))
