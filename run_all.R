# Makes everything from data/sdtm/: ADaM datasets, comparison of ADSL, conformance checks and tables.
# One program at a time, each in its own R session. Stops at the first program that fails.
# Run from the project folder: Rscript run_all.R

programs <- c(
  # ADSL first: the other datasets read it
  "R/adsl.R", "qc/compare_adsl.R",
  "R/adtnss.R", "R/advs.R", "R/adae.R", "R/adex.R",
  "qc/check_conformance.R",
  sort(list.files("R/tables", pattern = "^t_.*[.]R$", full.names = TRUE))
)

rscript <- file.path(R.home("bin"), "Rscript")
start <- Sys.time()
for (i in seq_along(programs)) {
  cat(sprintf("[%d/%d] %s\n", i, length(programs), programs[i]))
  if (system2(rscript, programs[i]) != 0) stop(programs[i], " failed")
}
cat("Done:", length(programs), "programs in", round(as.numeric(difftime(Sys.time(), start, units = "mins")), 1), "minutes\n")
