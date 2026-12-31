# Functions shared by the table programs. Presentation rules: docs/sap.md, section 11.
# Each table has two parts: the results as data (ARD, made with cards, not rounded) and the table made from them with gt.

library(dplyr, warn.conflicts = FALSE)

arms <- c("FICT-001 10 mg", "PLACEBO")
simulated_note <- "Simulated data from a fictional study."
efficacy_note <- "Simulated data from a fictional study. The analysis method was chosen after the data had been seen."
rounding_note <- "Each value is rounded separately; the difference is computed before rounding."
teae_note <- "Treatment-emergent: an adverse event that starts on or after Day 1."
populations <- c(
  screened = "Population: all screened subjects.",
  full = "Population: full analysis set (all randomized subjects).",
  safety = "Population: safety population (subjects with at least one double-blind dose)."
)

# Results as data --------------------------------------------------------------------------------------------------

# One plain table from the results of cards: levels as text, statistics as numbers
flatten_ard <- function(ard) {
  failed <- !vapply(ard$error, is.null, logical(1)) | !vapply(ard$warning, is.null, logical(1))
  if (any(failed)) stop("cards reported a problem in: ", paste(unique(ard$variable[failed]), collapse = ", "))
  as_text <- function(x) vapply(x, function(value) if (length(value) == 0) NA_character_ else as.character(value), character(1))

  ard <- as.data.frame(ard)
  for (name in c("group1", "group1_level", "group2", "group2_level", "group3", "group3_level", "variable_level")) {
    ard[[name]] <- if (is.null(ard[[name]])) NA_character_ else as_text(ard[[name]])
  }
  ard$stat <- vapply(ard$stat, as.numeric, numeric(1))
  ard[c(
    "group1", "group1_level", "group2", "group2_level", "group3", "group3_level",
    "variable", "variable_level", "context", "stat_name", "stat"
  )]
}

describe <- function(data, by, variables) {
  flatten_ard(cards::ard_summary(
    data,
    by = all_of(by), variables = all_of(variables),
    statistic = everything() ~ cards::continuous_summary_fns(c("N", "mean", "sd", "median", "min", "max"))
  ))
}

# n, N and p for each level. N is the number of records of `denominator` in the arm
tabulate_levels <- function(data, variables, denominator, by = NULL) {
  flatten_ard(cards::ard_tabulate(data, by = all_of(by), variables = all_of(variables), denominator = denominator))
}

# Subjects with at least one record in each level of a variable; a subject counts once per level (SAP 8.3)
count_subjects <- function(data, variable, adsl) {
  data |>
    distinct(USUBJID, TRTA, .data[[variable]]) |>
    tabulate_levels(variable, denominator = adsl, by = "TRTA")
}

# One statistic. Stops unless exactly one record matches, so a missing result cannot go into a table unnoticed
pick <- function(ard, stat, ...) {
  conditions <- list(stat_name = stat, ...)
  keep <- rep(TRUE, nrow(ard))
  for (name in names(conditions)) keep <- keep & ard[[name]] %in% as.character(conditions[[name]])
  if (sum(keep) != 1) stop(sum(keep), " results for: ", paste(names(conditions), conditions, sep = " = ", collapse = ", "))
  ard$stat[keep]
}

# Text of the cells ------------------------------------------------------------------------------------------------

# Rounds half away from zero, for display only
number <- function(x, digits) {
  rounded <- cards::round5(x, digits)
  formatC(ifelse(rounded == 0, 0, rounded), format = "f", digits = digits)
}

p_value <- function(p) if (p < 0.0001) "<0.0001" else number(p, 4)

n_percent <- function(ard, ...) {
  paste0(number(pick(ard, "n", ...), 0), " (", number(100 * pick(ard, "p", ...), 1), ")")
}

statistic_labels <- c("n", "Mean (SD)", "Median", "Minimum, maximum")

# `digits` is the number of decimals of the collected value (SAP 11)
statistic_cells <- function(ard, digits, ...) {
  c(
    number(pick(ard, "N", ...), 0),
    paste0(number(pick(ard, "mean", ...), digits + 1), " (", number(pick(ard, "sd", ...), digits + 2), ")"),
    number(pick(ard, "median", ...), digits + 1),
    paste0(number(pick(ard, "min", ...), digits), ", ", number(pick(ard, "max", ...), digits))
  )
}

# Rows of a table: a label, its level (0 or more), if it is a heading, and one column of text per arm
table_rows <- function(label, ..., level = 0, heading = FALSE) {
  tibble(label = label, level = level, heading = heading, ...)
}

heading_row <- function(label, columns, level = 0) {
  row <- table_rows(label, level = level, heading = TRUE)
  row[columns] <- ""
  row
}

arm_label <- function(arm, n) paste0(ifelse(arm == "PLACEBO", "Placebo", arm), " (N=", n, ")")

# Output -----------------------------------------------------------------------------------------------------------

# columns: named labels of the columns of cells. spanners: named list, label = columns below it
make_gt <- function(table) {
  # 850 px in all is the width of a landscape page in the RTF
  label_width <- min(400, 850 - 150 * length(table$columns))
  # gt does not see local variables in these formulas, so the number is written in the formula itself
  widths <- list(as.formula(paste0("label ~ gt::px(", label_width, ")")), everything() ~ gt::px(150))
  indent <- strrep("\u00a0", 4 * table$rows$level)
  shown <- table$rows |>
    mutate(label = paste0(indent, if_else(heading, paste0("**", label, "**"), label))) |>
    select(label, all_of(names(table$columns)))

  result <- gt::gt(shown, id = gsub("[.]", "_", paste0("t_", table$number))) |>
    gt::tab_header(title = paste("Table", table$number), subtitle = table$title) |>
    gt::cols_label(.list = c(list(label = ""), as.list(table$columns))) |>
    gt::cols_align("left", columns = "label") |>
    gt::cols_align("center", columns = names(table$columns)) |>
    gt::cols_width(.list = widths) |>
    # Bold as Markdown: gt does not write the bold style of a cell in RTF
    gt::fmt_markdown(columns = "label", rows = which(table$rows$heading))
  for (name in names(table$spanners)) {
    result <- gt::tab_spanner(result, label = name, columns = all_of(table$spanners[[name]]))
  }
  for (note in table$footnotes) result <- gt::tab_source_note(result, note)
  gt::tab_options(
    result,
    table.font.names = c("Arial", "Helvetica", "sans-serif"), table.font.size = gt::px(13),
    data_row.padding = gt::px(3), heading.align = "left", page.orientation = "landscape"
  )
}

save_table <- function(table, folder = "output") {
  for (name in file.path(folder, c("tables", "ard"))) dir.create(name, showWarnings = FALSE, recursive = TRUE)
  name <- gsub("[.]", "_", paste0("t_", table$number))
  result <- make_gt(table)
  gt::gtsave(result, file.path(folder, "tables", paste0(name, ".html")))
  gt::gtsave(result, file.path(folder, "tables", paste0(name, ".rtf")))

  # 15 significant digits: the results are not rounded
  ard <- table$ard
  ard$stat <- formatC(ard$stat, digits = 15, format = "g", width = 1)
  write.csv(ard, file.path(folder, "ard", paste0(name, ".csv")), row.names = FALSE, na = "")
  message("Table ", table$number, ": ", nrow(table$rows), " rows, ", nrow(ard), " results")
}
