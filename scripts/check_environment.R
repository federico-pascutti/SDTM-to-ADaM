# Loads every package listed in DESCRIPTION, one at a time, and stops if any fails.
# Run from the project folder: Rscript scripts/check_environment.R

imports <- read.dcf("DESCRIPTION", fields = "Imports")[1, 1]
packages <- trimws(strsplit(imports, ",")[[1]])

loads <- vapply(packages, function(package) {
  tryCatch({
    suppressPackageStartupMessages(library(package, character.only = TRUE))
    TRUE
  }, error = function(e) {
    message(package, ": ", conditionMessage(e))
    FALSE
  })
}, logical(1))

cat("R", as.character(getRversion()), "\n")
for (package in packages[loads]) {
  cat(package, as.character(packageVersion(package)), "\n")
}

if (!all(loads)) {
  stop("Packages that do not load: ", paste(packages[!loads], collapse = ", "))
}
cat("All", length(packages), "packages load.\n")
