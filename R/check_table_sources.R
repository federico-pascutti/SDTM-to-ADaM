# Table programs read data only with read_adam() (SAP 3.1).
# find_other_reads() returns every place where a program uses something else that can read data. It works on the parsed code,
# not on the text, so comments do not count and the way a path is built does not matter.

# Not allowed in any form: called, given to another function, or named in a string, as in do.call("read_xpt", ...)
reader_pattern <- "^(read|fread|vroom|import|open_dataset)"
reader_exceptions <- "read_adam"
other_readers <- c("gzfile", "bzfile", "xzfile", "socketConnection", "sys.source", "dbConnect", "dbReadTable", "dbGetQuery")

# Not allowed as a call. These are also common names for objects and arguments
reader_calls <- c("load", "scan", "file", "url", "unz", "pipe", "fifo", "data", "attach", "source", "system", "system2",
                  "eval", "parse", "get", "mget", "getExportedValue", "getFromNamespace")

# A program can load read_adam() and other table programs, which are checked too
allowed_source <- "^source\\(\"R/(read_adam|tables/[A-Za-z0-9_-]+)[.]R\"\\)$"

is_reader <- function(name) {
  (grepl(reader_pattern, name) & !name %in% reader_exceptions) | name %in% other_readers
}

find_other_reads <- function(files) {
  hits <- lapply(files, function(file) {
    tokens <- getParseData(parse(file, keep.source = TRUE), includeText = TRUE)
    if (is.null(tokens)) return(NULL)

    names <- tokens$token %in% c("SYMBOL", "SYMBOL_FUNCTION_CALL", "STR_CONST")
    value <- gsub("^[\"'`]|[\"'`]$", "", tokens$text)
    called <- tokens$token == "SYMBOL_FUNCTION_CALL"

    # Text of the whole call, for source("...")
    parent <- function(id) tokens$parent[match(id, tokens$id)]
    call_text <- tokens$text[match(parent(tokens$parent), tokens$id)]
    source_ok <- called & value == "source" & grepl(allowed_source, call_text)

    # read_adam() cannot be redefined in a table program
    assigned <- tokens$parent[tokens$token %in% c("LEFT_ASSIGN", "EQ_ASSIGN", "RIGHT_ASSIGN")]
    redefined <- tokens$token == "SYMBOL" & value == "read_adam" & parent(tokens$parent) %in% assigned

    bad <- (names & is_reader(value)) | (called & value %in% reader_calls & !source_ok) | redefined
    if (!any(bad)) return(NULL)
    data.frame(file = basename(file), line = tokens$line1[bad], name = value[bad])
  })
  do.call(rbind, hits)
}
