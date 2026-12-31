# Observed value and change from baseline by parameter and visit: tables 14.2.3 and 14.3.5 (SAP 7.4 and 8.4).

# digits: decimals of the collected value, by PARAMCD, in the order of the table
make_visit_table <- function(data, arm, n, digits, number, title, footnotes) {
  records <- filter(data, ANL01FL == "Y")
  after <- filter(records, AVISITN > 2)
  ard <- bind_rows(
    describe(records, c(arm, "PARAMCD", "AVISIT"), "AVAL"),
    describe(after, c(arm, "PARAMCD", "AVISIT"), "CHG")
  )

  visits <- c("Baseline", "Week 2", "Week 4")
  cells <- function(variable, treatment, code, visit) {
    if (variable == "CHG" && visit == "Baseline") return(rep("", length(statistic_labels)))
    statistic_cells(ard, digits[[code]], group1_level = treatment, group2_level = code, group3_level = visit, variable = variable)
  }
  columns <- c("active_value", "active_change", "placebo_value", "placebo_change")
  rows <- bind_rows(lapply(names(digits), function(code) {
    label <- as.vector(unique(records$PARAM[records$PARAMCD == code]))
    bind_rows(
      heading_row(label, columns),
      lapply(visits, function(visit) {
        bind_rows(
          heading_row(visit, columns, level = 1),
          table_rows(
            statistic_labels,
            active_value = cells("AVAL", arms[1], code, visit), active_change = cells("CHG", arms[1], code, visit),
            placebo_value = cells("AVAL", arms[2], code, visit), placebo_change = cells("CHG", arms[2], code, visit),
            level = 2
          )
        )
      })
    )
  }))
  list(
    number = number, title = title, ard = ard, rows = rows,
    columns = setNames(rep(c("Observed value", "Change from baseline"), 2), columns),
    spanners = setNames(list(columns[1:2], columns[3:4]), arm_label(arms, n)),
    footnotes = footnotes
  )
}
