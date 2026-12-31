source("renv/activate.R")
options(
  # Dated snapshot with binary packages for Ubuntu 26.04 (resolute).
  repos = c(CRAN = "https://packagemanager.posit.co/cran/__linux__/resolute/2026-12-30"),
  # The server sends binaries only when the user agent names the R version and platform.
  HTTPUserAgent = sprintf(
    "R/%s R (%s)", getRversion(),
    paste(getRversion(), R.version$platform, R.version$arch, R.version$os)
  ),
  # One package at a time: the project is built on a machine with little memory.
  # renv ignores Ncpus and runs 4 installations at once by default.
  Ncpus = 1,
  renv.config.install.jobs = 1L
)

# Workaround for WSL 1 only; it does nothing on any other system.
# GNU tar 1.35 fails there with "Cannot open: Function not implemented", so packages are unpacked with
# R's internal tar. Two settings are needed (checked in the code of renv 1.3.1):
# - renv.tar.exe is for the archives that renv unpacks itself. The value must be "", which makes renv use
#   the internal tar; "internal" would be run as if it were a program.
# - R_INSTALL_TAR is for the archives that renv passes to R CMD INSTALL.
# The kernel release ends in "-Microsoft" on WSL 1 and in "-microsoft-standard-WSL2" on WSL 2.
if (grepl("-Microsoft$", Sys.info()[["release"]])) {
  options(renv.tar.exe = "")
  Sys.setenv(R_INSTALL_TAR = "internal")
}
