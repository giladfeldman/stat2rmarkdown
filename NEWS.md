# stat2rmarkdown 0.2.0

New: the converter contract (escaping and status), for the four converters to adopt.

* One escaping function per output language: `esc_r_string()`, `esc_r_name()`,
  `esc_r_comment()`, `esc_markdown()`, `esc_verbatim()`, `esc_yaml()`, `esc_html()`. Each is
  tested by a round trip through the parser of its language with a hostile input set.
* A conversion ledger: `new_ledger()`, `ledger_register()`, `ledger_resolve()`,
  `conversion_result()`, `result_to_list()`, `generate_status_section()`,
  `generate_status_chunks()`, `read_status_marker()`. A result is `complete` only when every
  directive was converted, no chunk failed while knitting and no result was noted as missing.
  Errors that generated code catches itself are counted through `.s2r_knit$note()`.

Fixed:

* `read_status_marker()` reads the marker as pandoc writes it when no chunk failed, and
  `esc_markdown()` writes parentheses and brackets as entities, so they are not shown as a formula.
* `quote_var()` escaped nothing inside the backticks, so a variable name containing a
  backtick could add code to the generated document; reserved words and names starting with
  `_` or a digit-dot were returned unquoted. It now follows `esc_r_name()`.
* `generate_yaml_header()` wrote title, author, date and theme into the header unescaped.
  `date` now defaults to `NULL` (the knit date).
* `generate_setup_chunk()` validates package names and option names and writes string options
  as quoted strings; it installs the knit-time failure counter by default.
* `generate_session_footer()` escapes the tool name and requires a plain http(s) address.
* `render_jmv_tables()` and `render_model_table()` escape every cell; tables that cannot be
  shown leave a visible note and a warning instead of nothing; an unnamed group is walked;
  `heading_level` now writes a heading (default `NULL` keeps the caption).
* jmv table text is read by column position: an empty cell no longer moves the values after
  it under the wrong heading, and note lines are no longer data rows. When columns cannot be
  told apart the table's own text is shown verbatim.
* `render_model_table()`: the `modelsummary` table is written as a raw HTML block. Written as
  plain text, pandoc read its indented lines as a code block and the report showed the
  table's HTML source instead of the table.
* `safe_as_numeric()`: values an SPSS file declares as missing (`na_values`, `na_range`) become
  `NA` instead of being kept as numbers; logical input is converted; unsupported types are an
  error; lost values are counted in one warning for factors and character vectors alike.
* `validate_vars()` warns when a name matched only by ignoring case and names the real column;
  a name matching two columns that differ only by case is an error.
* `create_output_dir()` raises an error when the directory cannot be created, and two calls in
  the same second get different directories.
* `log_message()` keeps one message on one line.
* ORCID corrected in `DESCRIPTION`, `CITATION.cff` and the package help page.
* Unused imports (`glue`, `stringr`) removed; `rmarkdown`, `yaml`, `haven` added to Suggests;
  `NEWS.md` is now part of the built package.

Changed behaviour (a caller of 0.1.1 may need to adapt):

* `quote_var("")` and `quote_var(NA)` are errors; reserved words and names such as `_x` are
  backticked.
* `generate_yaml_header()`: title, author and date are shown as typed (Markdown and inline R
  code in them are no longer interpreted); a vector or `NA` is an error.
* `generate_setup_chunk()`: string options are quoted for you (pass `"80%"`, not `"'80%'"`);
  a vector option is an error; `cache` cannot be combined with the failure counter.
* `generate_session_footer()`: an address with spaces, brackets or parentheses is an error.
* `render_jmv_tables()` and `render_model_table()` return a value, stop when the document is
  rendered to a format other than HTML, and `render_model_table(NULL)` is an error. Data-frame
  cells are shown literally (HTML in them is no longer interpreted); row names that carry
  labels are kept as a first column. Visible elements that are not tables leave a note unless
  `report_other = FALSE`.
* `safe_as_numeric()`: a matrix, a date, `NULL` and other unsupported types are an error;
  logical input returns numbers.
* `validate_vars()` can warn (case-only match) or stop (ambiguous match).
* `log_message()`: `level` must be exactly `INFO`, `WARN` or `ERROR`.

# stat2rmarkdown 0.1.1

* `generate_session_footer()` default `repo_url` now points at the public
  `giladfeldman/stat2rmarkdown` repository instead of the private app repo,
  which readers of a generated report could not open.
* `render_jmv_tables()` skips jmv tables marked `visible = FALSE`.
* Full README, CITATION.cff and man pages.

# stat2rmarkdown 0.1.0

* Initial release of shared core utilities.
* Extracted common functions from stata2rmarkdown and spss2rmarkdown:
  - `%||%` null-coalescing operator
  - `quote_var()` for safe variable quoting
  - `create_output_dir()` for timestamped output directories
  - `validate_vars()` for variable existence checks
  - `safe_as_numeric()` for safe type conversion
  - `log_message()` for logging with timestamps
* Added R Markdown skeleton generators:
  - `generate_yaml_header()` for YAML front matter
  - `generate_setup_chunk()` for setup code chunks
  - `generate_session_footer()` for session info sections
* Added HTML rendering helpers: `generate_style_block()`, `render_jmv_tables()` and
  `render_model_table()`.
* Documentation: README rewritten to cover every exported function, with a runnable
  Quickstart, limitations and citation; added `CITATION.cff`, `CONTRIBUTING.md` and help
  pages for every export. `tools/check_docs_coverage.R` (pinned by
  `tests/testthat/test-docs-coverage.R`) fails when an export is missing from the README.
  `DESCRIPTION` `URL`/`BugReports` now point at this repository.
