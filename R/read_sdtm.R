# Reads one SDTM dataset of data/sdtm/, after checking its SHA-256 against MANIFEST.csv.
# Every program reads its input with this function, so no result can come from a changed input file.
# Blank text is returned as it is in the file ("").

read_sdtm <- function(dataset, folder = "data/sdtm") {
  manifest <- read.csv(file.path(folder, "MANIFEST.csv"))
  entry <- manifest[manifest$dataset == toupper(dataset), ]
  if (nrow(entry) != 1) stop("Not in MANIFEST.csv: ", dataset)

  path <- file.path(folder, entry$file)
  if (!file.exists(path)) stop("Missing input file: ", path)
  if (!identical(unname(tools::sha256sum(path)), entry$sha256)) stop("SHA-256 differs from MANIFEST.csv: ", path)

  data <- haven::read_xpt(path)
  if (nrow(data) != entry$records) stop("Number of records differs from MANIFEST.csv: ", path)
  data
}
