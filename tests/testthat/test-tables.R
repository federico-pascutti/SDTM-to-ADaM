# Tables 14.x. Expected results are counted here directly from ADaM with base R, without cards and without the table programs.
programs <- list.files(root_file("R", "tables"), pattern = "^t_.*[.]R$", full.names = TRUE)

# The programs load their helpers and data with paths from the root of the repository
at_root <- function(code) {
  old <- setwd(root_file())
  on.exit(setwd(old))
  code
}
programs_env <- new.env()
programs_env$source <- function(file) base::source(file, local = programs_env)
at_root(for (program in programs) base::source(program, local = programs_env))
tables <- at_root(with(programs_env, list(
  "14.1.1" = make_t_14_1_1(read_adam("ADSL")),
  "14.1.2" = make_t_14_1_2(read_adam("ADSL")),
  "14.1.3" = make_t_14_1_3(read_adam("ADEX"), read_adam("ADSL")),
  "14.2.1" = make_t_14_2_1(read_adam("ADTNSS"), read_adam("ADSL")),
  "14.2.2" = make_t_14_2_2(read_adam("ADTNSS"), read_adam("ADSL")),
  "14.2.3" = make_t_14_2_3(read_adam("ADTNSS"), read_adam("ADSL")),
  "14.3.1.1" = make_t_14_3_1_1(read_adam("ADAE"), read_adam("ADSL")),
  "14.3.1.2" = make_t_14_3_1_2(read_adam("ADAE"), read_adam("ADSL")),
  "14.3.1.3" = make_t_14_3_1_3(read_adam("ADAE"), read_adam("ADSL")),
  "14.3.5" = make_t_14_3_5(read_adam("ADVS"), read_adam("ADSL"))
)))

adsl <- adam("ADSL")
adtnss <- adam("ADTNSS")
advs <- adam("ADVS")
adae <- adam("ADAE")
adex <- adam("ADEX")
arms <- c("FICT-001 10 mg", "PLACEBO")
file_name <- function(number) paste0("t_", gsub("[.]", "_", number))

# Rounds half away from zero, written again here
half_away <- function(x, digits) {
  value <- sign(x) * floor(abs(x) * 10^digits + 0.5 + 1e-8) / 10^digits
  sub("^-(0([.]0*)?)$", "\\1", sprintf(paste0("%.", digits, "f"), value))
}
expected_statistics <- function(x, d) {
  c(
    as.character(length(x)), paste0(half_away(mean(x), d + 1), " (", half_away(sd(x), d + 2), ")"),
    half_away(median(x), d + 1), paste0(half_away(min(x), d), ", ", half_away(max(x), d))
  )
}
expected_percent <- function(n, total) paste0(n, " (", half_away(100 * n / total, 1), ")")
cells <- function(number, label, column) {
  rows <- tables[[number]]$rows
  rows[[column]][rows$label == label]
}
# The 4 rows of statistics below a heading
below <- function(rows, heading, column, size = 4) rows[[column]][which(rows$label == heading)[1] + seq_len(size)]

test_that("there is one program, one HTML, one RTF and one results file for each table of the SAP", {
  sap <- readLines(root_file("docs", "sap.md"))
  listed <- regmatches(sap, regexpr("(?<=^\\| )14[.][0-9.]+(?= \\|)", sap, perl = TRUE))
  expect_equal(sort(names(tables)), sort(listed))
  expect_setequal(basename(programs), paste0(file_name(listed), ".R"))
  expect_setequal(list.files(root_file("output", "tables")), c(paste0(file_name(listed), ".html"), paste0(file_name(listed), ".rtf")))
  expect_setequal(list.files(root_file("output", "ard")), paste0(file_name(listed), ".csv"))
})

test_that("titles and footnotes are the ones of the SAP and the shells", {
  shells <- readLines(root_file("spec", "tlf_shells.md"))
  starts <- grep("^## ", shells)
  for (number in names(tables)) {
    start <- grep(paste0("^## ", gsub("[.]", "[.]", number), " "), shells)
    expect_equal(tables[[number]]$title, sub("^## [0-9.]+ ", "", shells[start]))
    end <- c(starts[starts > start], length(shells) + 1)[1] - 1
    section <- gsub("\\s+", " ", paste(shells[start:end], collapse = " "))
    quoted <- regmatches(section, gregexpr("(?<=[Ff]ootnotes: |[Ff]ootnote: |; )\"[^\"]+\"", section, perl = TRUE))[[1]]
    for (note in gsub("\"", "", quoted)) {
      expect_true(note %in% tables[[number]]$footnotes, info = paste(number, note))
    }
  }
})

test_that("every table has the footnotes on population and simulated data, and the three efficacy tables the one on the method", {
  simulated <- "Simulated data from a fictional study."
  efficacy <- paste(simulated, "The analysis method was chosen after the data had been seen.")
  teae <- "Treatment-emergent: an adverse event that starts on or after Day 1."
  for (number in names(tables)) {
    notes <- tables[[number]]$footnotes
    expect_match(notes[1], "^Population: ")
    last <- if (startsWith(number, "14.2.")) efficacy else simulated
    expect_equal(notes[length(notes)], last, info = number)
    expect_equal(teae %in% notes, startsWith(number, "14.3.1."), info = number)
  }
  model <- "ANCOVA with treatment, baseline TNSS and site. Adjusted means give each site the same weight."
  expect_true(paste(model, "Observed Week 4 values only.") %in% tables[["14.2.1"]]$footnotes)
  expect_true(model %in% tables[["14.2.2"]]$footnotes)
  rounding <- "Each value is rounded separately; the difference is computed before rounding."
  for (number in names(tables)) {
    expect_equal(rounding %in% tables[[number]]$footnotes, number %in% c("14.2.1", "14.2.2"), info = number)
  }
})

test_that("each column of cells is under the heading of its arm, with the N of ADSL", {
  arm_label <- function(name, rows) paste0(name, " (N=", sum(rows), ")")
  full <- adsl$FASFL == "Y"
  safe <- adsl$SAFFL == "Y"
  randomized <- c(
    active = arm_label("FICT-001 10 mg", full & adsl$TRT01P == arms[1]), placebo = arm_label("Placebo", full & adsl$TRT01P == arms[2])
  )
  treated <- c(
    active = arm_label("FICT-001 10 mg", safe & adsl$TRT01A == arms[1]), placebo = arm_label("Placebo", safe & adsl$TRT01A == arms[2])
  )
  expect_equal(tables[["14.1.1"]]$columns, c(randomized, total = "Total"))
  expect_equal(tables[["14.1.2"]]$columns, c(randomized, total = "Total (N=60)"))
  for (number in c("14.2.1", "14.2.2")) expect_equal(tables[[number]]$columns, randomized, info = number)
  for (number in c("14.1.3", "14.3.1.1", "14.3.1.2", "14.3.1.3")) expect_equal(tables[[number]]$columns, treated, info = number)

  for (number in c("14.2.3", "14.3.5")) {
    expect_equal(tables[[number]]$columns, c(
      active_value = "Observed value", active_change = "Change from baseline",
      placebo_value = "Observed value", placebo_change = "Change from baseline"
    ), info = number)
    labels <- if (number == "14.2.3") randomized else treated
    expect_equal(tables[[number]]$spanners, setNames(
      list(c("active_value", "active_change"), c("placebo_value", "placebo_change")), labels
    ), info = number)
  }
})

test_that("the footnote on the population is the one of the table, and 14.1.1 explains its percentages", {
  population <- c(
    "14.1.1" = "all screened subjects.", "14.1.2" = "full", "14.1.3" = "safety", "14.2.1" = "full", "14.2.2" = "full",
    "14.2.3" = "full", "14.3.1.1" = "safety", "14.3.1.2" = "safety", "14.3.1.3" = "safety", "14.3.5" = "safety"
  )
  population[population == "full"] <- "full analysis set (all randomized subjects)."
  population[population == "safety"] <- "safety population (subjects with at least one double-blind dose)."
  for (number in names(tables)) {
    expect_equal(tables[[number]]$footnotes[1], paste("Population:", population[[number]]), info = number)
  }
  expect_equal(
    tables[["14.1.1"]]$footnotes[2],
    "Percentages: screen failures, of the screened subjects; all other rows, of the randomized subjects."
  )
})

# Text of the files in reading order: title, headings, rows and footnotes. Indentation is kept, empty cells are not
html_text <- function(path) {
  html <- paste(readLines(path, encoding = "UTF-8"), collapse = "\n")
  html <- gsub("\n", " ", sub(".*(<table )", "\\1", html))
  html <- gsub("</(td|th)>", "\n", html)
  html <- gsub("&lt;", "<", gsub("&gt;", ">", gsub("&amp;", "&", gsub("&nbsp;", "\u00a0", gsub("<[^>]+>", "", html)))))
  lines <- gsub("^[ \t]+|[ \t]+$", "", strsplit(html, "\n")[[1]])
  lines[lines != ""]
}
rtf_text <- function(path) {
  lines <- grep("[\\]cell$", readLines(path, warn = FALSE), value = TRUE)
  lines <- unlist(strsplit(lines, "[\\]line "))
  lines <- gsub("[\\]u160 ?", "\u00a0", gsub("[\\]u178 ?", "\u00b2", lines))
  lines <- gsub("[{}]", "", gsub("[\\][a-z]+[0-9]* ?", "", lines))
  lines <- gsub("^ +| +$", "", lines)
  lines[lines != ""]
}

test_that("the HTML and RTF files have the whole table in order, and the results file is not rounded", {
  for (number in names(tables)) {
    table <- tables[[number]]
    body <- t(as.matrix(cbind(paste0(strrep("\u00a0", 4 * table$rows$level), table$rows$label), table$rows[names(table$columns)])))
    expected <- c(
      paste("Table", number), table$title, names(table$spanners), unname(table$columns), as.vector(body), table$footnotes
    )
    expected <- expected[expected != ""]
    path <- function(folder, type) root_file("output", folder, paste0(file_name(number), type))
    expect_equal(html_text(path("tables", ".html")), expected, info = number)
    expect_equal(rtf_text(path("tables", ".rtf")), expected, info = number)

    rtf <- readLines(path("tables", ".rtf"), warn = FALSE)
    expect_equal(sum(grepl("[\\]b ", rtf)), sum(table$rows$heading), info = number)

    ard <- read.csv(path("ard", ".csv"))
    expect_equal(ard$stat, table$ard$stat, info = number)
    expect_equal(ard$stat_name, table$ard$stat_name)
  }
})

test_that("14.1.1: disposition", {
  randomized <- adsl[adsl$FASFL == "Y", ]
  rows <- tables[["14.1.1"]]$rows
  expect_equal(cells("14.1.1", "Screened", "total"), "64")
  expect_equal(cells("14.1.1", "Screen failures, n (%)", "total"), expected_percent(4, 64))
  reasons <- table(adsl$SCRFREAS[adsl$SCRFREAS != ""])
  shown <- rows[rows$label %in% names(reasons), ]
  expect_equal(shown$label, names(reasons))
  expect_equal(shown$total, expected_percent(as.vector(reasons), 64))
  expect_true(all(shown$active == "" & shown$placebo == ""))

  conditions <- list(
    "Treated, n (%)" = randomized$SAFFL == "Y",
    "Completed the study, n (%)" = randomized$EOSSTT == "COMPLETED",
    "Discontinued the study, n (%)" = randomized$EOSSTT == "DISCONTINUED",
    "Adverse event" = randomized$DCSREAS == "ADVERSE EVENT",
    "Withdrawal by subject" = randomized$DCSREAS == "WITHDRAWAL BY SUBJECT"
  )
  expect_equal(rows$label[-seq_len(3 + length(reasons) - 1)], c("Randomized", names(conditions)))
  for (label in names(conditions)) {
    yes <- conditions[[label]]
    expect_equal(cells("14.1.1", label, "active"), expected_percent(sum(yes & randomized$TRT01P == arms[1]), 30), info = label)
    expect_equal(cells("14.1.1", label, "placebo"), expected_percent(sum(yes & randomized$TRT01P == arms[2]), 30), info = label)
    expect_equal(cells("14.1.1", label, "total"), expected_percent(sum(yes), 60), info = label)
  }
  expect_equal(unlist(rows[rows$label == "Randomized", c("active", "placebo", "total")], use.names = FALSE), c("30", "30", "60"))
})

test_that("14.1.2: demographic and baseline characteristics", {
  data <- adsl[adsl$FASFL == "Y", ]
  groups <- list(active = data$TRT01P == arms[1], placebo = data$TRT01P == arms[2], total = rep(TRUE, nrow(data)))
  rows <- tables[["14.1.2"]]$rows
  continuous <- list(
    "Age (years)" = list("AGE", 0), "Height (cm)" = list("HEIGHTBL", 0), "Weight (kg)" = list("WEIGHTBL", 1),
    "Body mass index (kg/m\u00b2)" = list("BMIBL", 1), "Baseline TNSS (0-12)" = list("TNSSBL", 0)
  )
  categorical <- list(
    "Sex, n (%)" = list("SEX", c("M", "F")),
    "Race, n (%)" = list("RACE", c("AMERICAN INDIAN OR ALASKA NATIVE", "WHITE", "NOT REPORTED")),
    "Ethnicity, n (%)" = list("ETHNIC", c("HISPANIC OR LATINO", "NOT HISPANIC OR LATINO", "NOT REPORTED")),
    "Country, n (%)" = list("COUNTRY", c("ARG", "CHL", "MEX"))
  )
  expect_equal(rows$label[rows$heading], c("Age (years)", names(categorical), names(continuous)[-1]))
  for (group in names(groups)) {
    for (label in names(continuous)) {
      x <- data[[continuous[[label]][[1]]]][groups[[group]]]
      expect_equal(below(rows, label, group), expected_statistics(x, continuous[[label]][[2]]), info = paste(label, group))
    }
    for (label in names(categorical)) {
      x <- data[[categorical[[label]][[1]]]]
      values <- categorical[[label]][[2]]
      expect_setequal(x, values)
      n <- vapply(values, function(value) sum(x[groups[[group]]] == value), numeric(1), USE.NAMES = FALSE)
      expect_equal(below(rows, label, group, length(values)), expected_percent(n, sum(groups[[group]])), info = paste(label, group))
    }
  }
})

test_that("14.1.3: exposure and compliance", {
  rows <- tables[["14.1.3"]]$rows
  decimals <- c(TRTDUR = 0, TABTAKEN = 0, COMPL = 1)
  for (code in names(decimals)) {
    label <- unique(adex$PARAM[adex$PARAMCD == code])
    for (i in 1:2) {
      x <- adex$AVAL[adex$PARAMCD == code & adex$TRTA == arms[i]]
      expect_equal(below(rows, label, c("active", "placebo")[i]), expected_statistics(x, decimals[[code]]), info = code)
    }
  }
})

# Second programming of the analysis of covariance: normal equations and contrasts by hand, without emmeans
ancova_by_hand <- function(data) {
  active <- as.numeric(data$TRTP == arms[1])
  site_2 <- as.numeric(data$SITEID == "102")
  site_3 <- as.numeric(data$SITEID == "103")
  x <- cbind(1, active, data$BASE, site_2, site_3)
  y <- data$AVAL - data$BASE
  inverse <- solve(t(x) %*% x)
  beta <- inverse %*% t(x) %*% y
  df <- length(y) - ncol(x)
  variance <- sum((y - x %*% beta)^2) / df
  estimate <- function(contrast) {
    c(value = sum(contrast * beta), se = sqrt(variance * as.numeric(t(contrast) %*% inverse %*% contrast)))
  }
  # Each site has a weight of 1/3, at the mean baseline
  mean_active <- estimate(c(1, 1, mean(data$BASE), 1 / 3, 1 / 3))
  mean_placebo <- estimate(c(1, 0, mean(data$BASE), 1 / 3, 1 / 3))
  difference <- estimate(c(0, 1, 0, 0, 0))
  t_value <- difference[["value"]] / difference[["se"]]
  limits <- difference[["value"]] + c(-1, 1) * qt(0.975, df) * difference[["se"]]
  list(
    active = mean_active, placebo = mean_placebo, difference = difference, limits = limits, df = df,
    p = 2 * pt(-abs(t_value), df)
  )
}

for (number in c("14.2.1", "14.2.2")) {
  test_that(paste(number, "has the same results as the second programming of the analysis of covariance"), {
    flag <- if (number == "14.2.1") "ANL01FL" else "ANL02FL"
    data <- adtnss[adtnss$PARAMCD == "TNSSTOT" & adtnss$AVISITN == 4 & adtnss[[flag]] == "Y", ]
    expect_equal(as.vector(table(data$TRTP)), if (number == "14.2.1") c(30, 28) else c(30, 30))
    second <- ancova_by_hand(data)
    ard <- tables[[number]]$ard
    result <- function(level, stat) ard$stat[ard$context == "ancova" & ard$group1_level == level & ard$stat_name == stat]
    contrast <- "FICT-001 10 mg - PLACEBO"
    expect_equal(result(arms[1], "adjusted_mean"), second$active[["value"]])
    expect_equal(result(arms[1], "adjusted_mean_se"), second$active[["se"]])
    expect_equal(result(arms[2], "adjusted_mean"), second$placebo[["value"]])
    expect_equal(result(arms[2], "adjusted_mean_se"), second$placebo[["se"]])
    expect_equal(result(contrast, "difference"), second$difference[["value"]])
    expect_equal(result(contrast, "difference_se"), second$difference[["se"]])
    expect_equal(c(result(contrast, "conf_low"), result(contrast, "conf_high")), second$limits)
    expect_equal(result(contrast, "df"), second$df)
    expect_equal(result(contrast, "p_value"), second$p)

    value_error <- function(x) paste0(half_away(x[["value"]], 1), " (", half_away(x[["se"]], 2), ")")
    expect_equal(cells(number, "Adjusted mean change (SE)", "active"), value_error(second$active))
    expect_equal(cells(number, "Adjusted mean change (SE)", "placebo"), value_error(second$placebo))
    expect_equal(cells(number, "Difference from placebo (SE)", "active"), value_error(second$difference))
    expect_equal(
      cells(number, "95 % confidence interval", "active"),
      paste0("(", half_away(second$limits[1], 1), ", ", half_away(second$limits[2], 1), ")")
    )
    expect_equal(cells(number, "p-value (two-sided)", "active"), half_away(second$p, 4))
    for (i in 1:2) {
      column <- c("active", "placebo")[i]
      arm <- data[data$TRTP == arms[i], ]
      expect_equal(cells(number, "n", column), as.character(nrow(arm)))
      expect_equal(cells(number, "Baseline, mean (SD)", column), expected_statistics(arm$BASE, 0)[2])
      expect_equal(cells(number, "Week 4, mean (SD)", column), expected_statistics(arm$AVAL, 0)[2])
      expect_equal(cells(number, "Change from baseline, mean (SD)", column), expected_statistics(arm$CHG, 0)[2])
    }
  })
}

visit_tables <- list(
  "14.2.3" = list(data = adtnss, arm = "TRTP", digits = c(TNSSTOT = 0, TNSS01 = 0, TNSS02 = 0, TNSS03 = 0, TNSS04 = 0)),
  "14.3.5" = list(data = advs, arm = "TRTA", digits = c(SYSBP = 0, DIABP = 0, PULSE = 0, TEMP = 1))
)
for (number in names(visit_tables)) {
  test_that(paste(number, "has the values and changes by visit, in the order of the shell"), {
    item <- visit_tables[[number]]
    data <- item$data[item$data$ANL01FL == "Y", ]
    rows <- tables[[number]]$rows
    labels <- vapply(names(item$digits), function(code) unique(data$PARAM[data$PARAMCD == code]), character(1), USE.NAMES = FALSE)
    expect_equal(rows$label[rows$level == 0], labels)
    for (i in seq_along(item$digits)) {
      block <- rows[(i - 1) * 16 + 1:16, ]
      expect_equal(block$label[block$level == 1], c("Baseline", "Week 2", "Week 4"))
      for (visit in c("Baseline", "Week 2", "Week 4")) {
        for (j in 1:2) {
          here <- data[data$PARAMCD == names(item$digits)[i] & data$AVISIT == visit & data[[item$arm]] == arms[j], ]
          column <- c("active", "placebo")[j]
          expect_equal(below(block, visit, paste0(column, "_value")), expected_statistics(here$AVAL, item$digits[[i]]))
          change <- if (visit == "Baseline") rep("", 4) else expected_statistics(here$CHG, item$digits[[i]])
          expect_equal(below(block, visit, paste0(column, "_change")), change)
        }
      }
    }
  })
}

events <- adae[adae$TRTEMFL == "Y", ]
subjects_with <- function(rows, arm) length(unique(events$USUBJID[rows & events$TRTA == arm]))
expect_subjects <- function(number, label, rows) {
  for (i in 1:2) {
    column <- c("active", "placebo")[i]
    expect_equal(cells(number, label, column), expected_percent(subjects_with(rows, arms[i]), 30), info = paste(number, label, column))
  }
}

test_that("14.3.1.1: overview of adverse events", {
  expect_equal(cells("14.3.1.1", "Number of events", "active"), "47")
  expect_equal(cells("14.3.1.1", "Number of events", "placebo"), "36")
  expect_subjects("14.3.1.1", "Any treatment-emergent adverse event", TRUE)
  expect_subjects("14.3.1.1", "Serious", events$AESER == "Y")
  expect_subjects("14.3.1.1", "Related to study drug", events$AEREL == "RELATED")
  expect_subjects("14.3.1.1", "Leading to withdrawal of study drug", events$AEACN == "DRUG WITHDRAWN")
})

test_that("14.3.1.2: adverse events by system organ class and preferred term, from high to low with FICT-001", {
  rows <- tables[["14.3.1.2"]]$rows
  expect_subjects("14.3.1.2", "Any treatment-emergent adverse event", TRUE)
  expect_setequal(rows$label[rows$level == 0][-1], events$AEBODSYS)
  expect_setequal(rows$label[rows$level == 1], events$AEDECOD)
  for (class in unique(events$AEBODSYS)) expect_subjects("14.3.1.2", class, events$AEBODSYS == class)
  for (term in unique(events$AEDECOD)) expect_subjects("14.3.1.2", term, events$AEDECOD == term)

  sorted <- function(column, values) {
    n <- vapply(values, function(value) subjects_with(events[[column]] == value, arms[1]), numeric(1))
    values[order(-n, values)]
  }
  expected <- unlist(lapply(sorted("AEBODSYS", unique(events$AEBODSYS)), function(class) {
    c(class, sorted("AEDECOD", unique(events$AEDECOD[events$AEBODSYS == class])))
  }))
  expect_equal(rows$label[-1], expected)
})

test_that("14.3.1.3: maximum severity and relationship, each subject once", {
  highest <- tapply(events$ASEVN, events$USUBJID, max)
  related <- tapply(events$AEREL == "RELATED", events$USUBJID, any)
  arm <- tapply(events$TRTA, events$USUBJID, function(x) x[1])
  for (i in 1:2) {
    column <- c("active", "placebo")[i]
    here <- arm == arms[i]
    for (severity in 1:3) {
      label <- c("Mild", "Moderate", "Severe")[severity]
      expect_equal(cells("14.3.1.3", label, column), expected_percent(sum(highest[here] == severity), 30), info = label)
    }
    expect_equal(cells("14.3.1.3", "Related", column), expected_percent(sum(related[here]), 30))
    expect_equal(cells("14.3.1.3", "Not related", column), expected_percent(sum(!related[here]), 30))
  }
})

test_that("numbers are rounded half away from zero, without a negative zero", {
  number <- programs_env$number
  expect_equal(number(c(2.5, -2.5, 3.5), 0), c("3", "-3", "4"))
  expect_equal(number(c(0.25, -0.25, -0.04, 1.005), c(1)), c("0.3", "-0.3", "0.0", "1.0"))
  expect_equal(number(1.005, 2), "1.01")
  expect_equal(programs_env$p_value(0.00009), "<0.0001")
  expect_equal(programs_env$p_value(0.0114), "0.0114")
})

test_that("a result that is missing or repeated stops the program", {
  ard <- tables[["14.1.1"]]$ard
  expect_error(programs_env$pick(ard, "n", variable = "SAFFL", variable_level = "N"), "0 results for")
  expect_error(programs_env$pick(ard, "n", variable = "SAFFL", variable_level = "Y"), "3 results for")
})

test_that("every RTF table fits in the page", {
  for (number in names(tables)) {
    rtf <- readLines(root_file("output", "tables", paste0(file_name(number), ".rtf")), warn = FALSE)
    value <- function(word) as.numeric(gsub("[^0-9]", "", unlist(regmatches(rtf, gregexpr(paste0("[\\\\]", word, "[0-9]+"), rtf)))))
    available <- value("paperw")[1] - value("margl")[1] - value("margr")[1]
    expect_lte(max(value("cellx")), available)
  }
})
