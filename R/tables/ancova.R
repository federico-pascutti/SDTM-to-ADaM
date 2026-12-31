# Analysis of covariance of tables 14.2.1 and 14.2.2 (SAP 7.1 and 7.3).

# CHG = treatment + baseline TNSS + site, without interaction. Nominal standard errors of the model.
# Adjusted means at the mean baseline of the subjects analyzed, with the same weight for each site
fit_ancova <- function(data) {
  data <- data.frame(
    CHG = as.numeric(data$CHG), BASE = as.numeric(data$BASE),
    TRTP = factor(as.vector(data$TRTP), arms), SITEID = factor(as.vector(data$SITEID))
  )
  if (anyNA(data)) stop("Missing value in the analysis of covariance")
  model <- lm(CHG ~ TRTP + BASE + SITEID, data = data)
  means <- emmeans::emmeans(model, "TRTP", weights = "equal")
  difference <- emmeans::contrast(means, list("FICT-001 10 mg - PLACEBO" = c(1, -1)))

  means <- as.data.frame(means)
  difference <- as.data.frame(summary(difference, infer = TRUE, level = 0.95))
  result <- function(level, names, values) {
    data.frame(
      group1 = "TRTP", group1_level = level, variable = "CHG", context = "ancova",
      stat_name = names, stat = as.numeric(values)
    )
  }
  bind_rows(
    lapply(arms, function(arm) {
      result(arm, c("adjusted_mean", "adjusted_mean_se"), means[means$TRTP == arm, c("emmean", "SE")])
    }),
    result(
      "FICT-001 10 mg - PLACEBO", c("difference", "difference_se", "conf_low", "conf_high", "df", "p_value"),
      difference[c("estimate", "SE", "lower.CL", "upper.CL", "df", "p.value")]
    )
  )
}

make_ancova_table <- function(adtnss, adsl, flag, number, title, footnotes) {
  records <- filter(adtnss, FASFL == "Y", PARAMCD == "TNSSTOT", AVISITN == 4, .data[[flag]] == "Y")
  ard <- bind_rows(describe(records, "TRTP", c("BASE", "AVAL", "CHG")), fit_ancova(records))

  mean_sd <- function(variable) {
    vapply(arms, function(arm) statistic_cells(ard, 0, group1_level = arm, variable = variable)[2], character(1))
  }
  with_error <- function(level, value, error) {
    paste0(number(pick(ard, value, group1_level = level), 1), " (", number(pick(ard, error, group1_level = level), 2), ")")
  }
  row <- function(label, cells) table_rows(label, active = cells[[1]], placebo = cells[[2]])
  contrast <- "FICT-001 10 mg - PLACEBO"
  limits <- c(pick(ard, "conf_low", group1_level = contrast), pick(ard, "conf_high", group1_level = contrast))

  rows <- bind_rows(
    row("n", vapply(arms, function(arm) number(pick(ard, "N", group1_level = arm, variable = "CHG"), 0), character(1))),
    row("Baseline, mean (SD)", mean_sd("BASE")),
    row("Week 4, mean (SD)", mean_sd("AVAL")),
    row("Change from baseline, mean (SD)", mean_sd("CHG")),
    row("Adjusted mean change (SE)", lapply(arms, with_error, "adjusted_mean", "adjusted_mean_se")),
    row("Difference from placebo (SE)", c(with_error(contrast, "difference", "difference_se"), "")),
    row("95 % confidence interval", c(paste0("(", number(limits[1], 1), ", ", number(limits[2], 1), ")"), "")),
    row("p-value (two-sided)", c(p_value(pick(ard, "p_value", group1_level = contrast)), ""))
  )
  n <- vapply(arms, function(arm) sum(adsl$FASFL == "Y" & adsl$TRT01P == arm), numeric(1))
  list(
    number = number, title = title, ard = ard, rows = rows,
    columns = c(active = arm_label(arms[1], n[[1]]), placebo = arm_label(arms[2], n[[2]])),
    footnotes = c(populations[["full"]], footnotes, rounding_note, efficacy_note)
  )
}
