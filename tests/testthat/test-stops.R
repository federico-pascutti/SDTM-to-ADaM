# SAP 3.6 lists the data checks that stop the programs. The list and the programs must agree.

# First text of each call to stop() in a program
stop_messages <- function(file) {
  found <- character()
  visit <- function(code) {
    if (is.call(code)) {
      if (identical(code[[1]], as.name("stop"))) {
        text <- Filter(is.character, as.list(code)[-1])
        found <<- c(found, sub("[: ]+$", "", trimws(text[[1]])))
      }
      for (part in as.list(code)) if (!missing(part)) visit(part)
    }
  }
  for (code in as.list(parse(file))) visit(code)
  found
}

test_that("every data check of the programs is in SAP 3.6, and every check of SAP 3.6 is in a program", {
  sap <- readLines(root_file("docs", "sap.md"))
  start <- grep("^### 3.6 Data checks that stop the program$", sap)
  expect_length(start, 1)
  section <- sap[start:(grep("^## 4[.]", sap) - 1)]
  documented <- sub("^.*[|] \"(.*)\" [|]$", "\\1", grep("\" [|]$", section, value = TRUE))
  expect_equal(anyDuplicated(documented), 0)

  programs <- c(
    list.files(root_file("R"), pattern = "[.]R$", full.names = TRUE),
    list.files(root_file("R", "tables"), pattern = "[.]R$", full.names = TRUE)
  )
  # These check the use of the functions and the agreement with the specification, not the data
  technical <- c("read_adam.R", "write_adam.R", "check_table_sources.R", "helpers.R")
  in_programs <- unlist(lapply(programs[!basename(programs) %in% technical], stop_messages))
  expect_gt(length(in_programs), 20)
  expect_setequal(documented, in_programs)
})
