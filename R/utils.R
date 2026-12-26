# utils.R
# Shared utility functions for statistical software to R Markdown converters

#' Null-coalescing operator
#'
#' @title Null-coalescing operator
#' @description Returns the left-hand side if it is not `NULL`, otherwise
#'   returns the right-hand side. This is a convenience operator used throughout
#'   the converter packages for default value handling.
#'
#' @param x Value to check.
#' @param y Default value to return if `x` is `NULL`.
#' @return `x` if not `NULL`, otherwise `y`.
#' @name null-coalesce
#' @export
#' @examples
#' # Returns the non-NULL value
#' "hello" %||% "default"
#'
#' # Returns the default when NULL
#' NULL %||% "default"
`%||%` <- function(x, y) if (!is.null(x)) x else y


#' Quote variable names for safe use in generated R code
#'
#' @title Quote variable names
#' @description Returns R code for one variable name: unchanged when it is an
#'   ordinary R name, otherwise wrapped in backticks with any backtick,
#'   backslash or line break inside it escaped. Reserved words (`if`, `TRUE`)
#'   and names starting with a digit or underscore are quoted. The result always
#'   parses to exactly that one name. This is the single-name form of
#'   [esc_r_name()]; the empty string and `NA` are refused with an error.
#'
#' @param var Character string. A single variable name.
#' @return Character string. The variable name, backtick-quoted if necessary.
#' @export
#' @examples
#' quote_var("simple_name")
#' quote_var("has space")
#' quote_var("2starts_with_digit")
quote_var <- function(var) {
  stopifnot(is.character(var), length(var) == 1L)
  esc_r_name(var)
}


#' Create a timestamped output directory
#'
#' @title Create output directory
#' @description Creates a subdirectory under `output_root` with a timestamped
#'   name of the form `YYYY-MM-DD-HH-MM-SS-base_name`. Special characters in
#'   `base_name` are replaced with underscores. The directory is created
#'   recursively if needed. If a directory of that name already exists (a second
#'   run in the same second) a numeric suffix is added, so two runs never share
#'   a directory. An error is raised when the directory cannot be created.
#'
#' @param base_name Character string. Base name for the directory (e.g., the
#'   analysis or file name).
#' @param output_root Character string. Parent directory under which the
#'   timestamped directory is created. Defaults to `"output"`.
#' @return Character string. The path to the newly created directory.
#' @export
#' @examples
#' \dontrun{
#' dir <- create_output_dir("my_analysis")
#' dir
#' # e.g. "output/2026-03-28-14-30-00-my_analysis"
#' }
create_output_dir <- function(base_name, output_root = "output") {
  stopifnot(is.character(base_name), length(base_name) == 1L, !is.na(base_name))
  stopifnot(is.character(output_root), length(output_root) == 1L, !is.na(output_root))
  timestamp <- format(Sys.time(), "%Y-%m-%d-%H-%M-%S")
  dir_name <- paste0(timestamp, "-", gsub("[^a-zA-Z0-9_-]", "_", base_name))
  if (!dir.exists(output_root)) dir.create(output_root, recursive = TRUE, showWarnings = FALSE)
  # dir.create() returns FALSE when the directory already exists, so the first
  # TRUE is a directory this call made and nobody else has.
  for (i in 0:999) {
    dir_path <- file.path(output_root, if (i == 0L) dir_name else paste0(dir_name, "-", i + 1L))
    if (isTRUE(suppressWarnings(dir.create(dir_path, recursive = FALSE))) && dir.exists(dir_path)) {
      return(dir_path)
    }
    if (!dir.exists(dir_path)) break
  }
  stop("Could not create an output directory under '", output_root, "'.", call. = FALSE)
}


#' Validate that variables exist in a data frame
#'
#' @title Validate variable names
#' @description Checks that all specified variable names exist as columns in
#'   the supplied data frame. By default the comparison ignores case, because
#'   SPSS treats variable names as case-insensitive (Stata and R do not: `age`
#'   and `Age` are different variables there). R code must still use the
#'   column's real spelling, so a match found only by ignoring case raises a
#'   warning that names the real column, and a name that matches two columns
#'   differing only by case is an error.
#'
#' @param data A data frame.
#' @param vars Character vector of required variable names.
#' @param case_sensitive Logical. Whether to perform case-sensitive matching.
#'   Defaults to `FALSE` for cross-package compatibility.
#' @return `TRUE` invisibly if all variables are found.
#' @export
#' @examples
#' df <- data.frame(Age = 1:3, Score = 4:6)
#' validate_vars(df, c("age", "score"))
#' validate_vars(df, c("Age"), case_sensitive = TRUE)
validate_vars <- function(data, vars, case_sensitive = FALSE) {
  stopifnot(is.data.frame(data), is.character(vars), !anyNA(vars))
  stopifnot(is.logical(case_sensitive), length(case_sensitive) == 1L, !is.na(case_sensitive))
  if (case_sensitive) {
    missing_vars <- vars[!vars %in% names(data)]
  } else {
    missing_vars <- vars[!tolower(vars) %in% tolower(names(data))]
    inexact <- setdiff(vars[!vars %in% names(data)], missing_vars)
    for (v in inexact) {
      hits <- names(data)[tolower(names(data)) == tolower(v)]
      if (length(hits) > 1L) {
        stop("Variable '", v, "' matches more than one column when case is ignored: ",
             paste(hits, collapse = ", "), call. = FALSE)
      }
      warning("Variable '", v, "' matched column '", hits, "' only by ignoring case; ",
              "R code must use '", hits, "'.", call. = FALSE)
    }
  }
  if (length(missing_vars) > 0L) {
    stop(
      "Variables not found in data: ",
      paste(missing_vars, collapse = ", "),
      call. = FALSE
    )
  }
  invisible(TRUE)
}


#' Safely convert a vector to numeric
#'
#' @title Safe numeric conversion
#' @description Converts factors, character vectors, logical vectors and
#'   haven-labelled vectors to numeric. For factors, converts through
#'   `as.character()` first to preserve level labels. Values an SPSS file
#'   declares as missing (`na_values` and `na_range` of a
#'   `haven_labelled_spss` vector) become `NA`, as they are in SPSS; they are
#'   not kept as numbers. When text cannot be read as a number it becomes `NA`
#'   and one warning says how many values were lost, for factors and character
#'   vectors alike. Vectors that are already numeric are returned as-is. Other
#'   types (dates, lists) are an error.
#'
#' @param x A vector (factor, character, logical, haven-labelled, or numeric).
#' @return A numeric vector.
#' @export
#' @examples
#' safe_as_numeric(factor(c("1", "2", "3")))
#' safe_as_numeric(c("1.5", "2.5", "not_a_number"))
#' safe_as_numeric(42)
safe_as_numeric <- function(x) {
  from_text <- function(txt) {
    out <- suppressWarnings(as.numeric(txt))
    lost <- sum(is.na(out) & !is.na(txt))
    if (lost > 0L) {
      .s2r_record(paste0(lost, " value(s) could not be read as numbers and became NA."))
      warning(lost, " value(s) could not be read as numbers and became NA.", call. = FALSE)
    }
    out
  }
  if (inherits(x, "haven_labelled")) {
    na_values <- attr(x, "na_values", exact = TRUE)
    na_range <- attr(x, "na_range", exact = TRUE)
    raw <- unclass(x)
    attributes(raw) <- NULL
    declared <- rep(FALSE, length(raw))
    if (!is.null(na_values)) declared <- declared | raw %in% na_values
    if (is.numeric(raw) && is.numeric(na_range) && length(na_range) == 2L) {
      declared <- declared | (!is.na(raw) & raw >= na_range[[1]] & raw <= na_range[[2]])
    }
    raw[declared] <- NA
    return(if (is.character(raw)) from_text(raw) else as.numeric(raw))
  }
  if (is.factor(x)) return(from_text(as.character(x)))
  if (is.character(x)) return(from_text(x))
  if (is.logical(x)) return(as.numeric(x))
  if (is.numeric(x) && is.null(dim(x)) && !inherits(x, c("Date", "POSIXt", "difftime"))) return(x)
  stop("safe_as_numeric() cannot convert an object of class '", class(x)[[1]], "'.", call. = FALSE)
}


#' Log a message with a timestamp
#'
#' @title Log message
#' @description Prints a formatted log message to the console with a timestamp
#'   and severity level. Useful for tracking progress during long-running
#'   conversion operations.
#'
#' @param msg Character string. The message to log.
#' @param level Character string. The log level, one of `"INFO"`, `"WARN"`,
#'   or `"ERROR"`. Defaults to `"INFO"`.
#' @return `NULL` invisibly. Called for its side effect of printing to the
#'   console.
#' @export
#' @examples
#' log_message("Processing file analysis.do")
#' log_message("Missing variable 'age'", level = "WARN")
#' log_message("Parse failed", level = "ERROR")
log_message <- function(msg, level = "INFO") {
  stopifnot(is.character(level), length(level) == 1L)
  if (!level %in% c("INFO", "WARN", "ERROR")) stop("`level` must be INFO, WARN or ERROR.", call. = FALSE)
  # One message is one line: a line break in `msg` must not start a new entry.
  msg <- gsub("\r\n|[\r\n]", "\\\\n", paste(as.character(msg), collapse = " "))
  timestamp <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  cat(sprintf("[%s] %s: %s\n", timestamp, level, msg))
  invisible(NULL)
}
