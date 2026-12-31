# Copies the clean SDTM datasets of SDTM-error-sim into data/sdtm/ and writes data/sdtm/MANIFEST.csv.
# The source folder is only read. Run once, from the project folder:
#   Rscript data-raw/import_sdtm.R ~/proyectos/SDTM-error-sim

source_commit <- "a498ecb35492a9f38e2fea74ba38cc28419cea54"
domains <- c("ae", "cm", "da", "dm", "ds", "ex", "ie", "mh", "qs", "ts", "vs")
target <- "data/sdtm"

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("Usage: Rscript data-raw/import_sdtm.R <SDTM-error-sim folder>")
source_repo <- path.expand(args[1])

git <- function(...) system2("git", c("-C", shQuote(source_repo), ...), stdout = TRUE)
if (!identical(git("rev-parse", "HEAD"), source_commit)) stop("The source repository is not at ", source_commit)
if (length(git("status", "--porcelain")) > 0) stop("The source repository has uncommitted changes")
if (length(list.files(target, pattern = "[.]xpt$")) > 0) stop(target, " already holds XPT files; they are frozen")

files <- paste0(domains, ".xpt")
from <- file.path(source_repo, "output", "clean", files)
to <- file.path(target, files)
dir.create(target, recursive = TRUE, showWarnings = FALSE)
if (!all(file.copy(from, to, overwrite = FALSE, copy.date = TRUE))) stop("A file was not copied")

sha256 <- unname(tools::sha256sum(to))
if (!identical(sha256, unname(tools::sha256sum(from)))) stop("A copy differs from its source")

manifest <- do.call(rbind, lapply(seq_along(files), function(i) {
  data <- haven::read_xpt(to[i])
  data.frame(
    file = files[i],
    dataset = toupper(domains[i]),
    label = attr(data, "label"),
    records = nrow(data),
    variables = ncol(data),
    sha256 = sha256[i],
    source_repository = "SDTM-error-sim",
    source_commit = source_commit,
    source_path = paste0("output/clean/", files[i])
  )
}))
write.csv(manifest, file.path(target, "MANIFEST.csv"), row.names = FALSE, quote = TRUE)
print(manifest[c("file", "records", "variables", "sha256")])
