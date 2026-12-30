#' Convert the raw campaign finance files to Parquet
#'
#' Converts each `.csv` file in `raw_dir` to a Parquet file of the same name in
#' `parquet_dir`. Any `.txt` files, such as the Texas Ethics Commission's
#' documentation, are copied there unchanged.
#'
#' Column types follow the Texas Ethics Commission's record layout, so they are
#' the same in every file: `*Dt` columns are dates, `*Amount` columns are
#' doubles, `*Id` columns and `reportInfoIdent` are 64-bit integers, and
#' everything else is text. That includes `filerIdent`, which has leading zeros.
#'
#' @param raw_dir Folder of `.csv` files, as created by [cf_download()].
#' @param parquet_dir Folder to hold the Parquet files. Created if it doesn't
#'   exist.
#' @param overwrite What to do if `parquet_dir` already contains files. `NULL`,
#'   the default, asks. `TRUE` replaces them without asking, and `FALSE` stops
#'   without changing them. Only `.parquet` files are removed, and only `.txt`
#'   files with the same name as one in `raw_dir` are replaced.
#'
#' @returns The paths of the Parquet files, invisibly, or `NULL` if you choose
#'   not to replace existing files.
#' @export
#' @examples
#' \dontrun{
#' cf_download()
#' cf_parquet()
#' }
cf_parquet <- function(
  raw_dir = "data-cf-raw",
  parquet_dir = "data-cf-parquet",
  overwrite = NULL
) {
  check_overwrite(overwrite)

  csvs <- list.files(raw_dir, "\\.csv$", full.names = TRUE, ignore.case = TRUE)
  if (length(csvs) == 0) {
    cli::cli_abort(c(
      "No {.file .csv} files found in {.path {raw_dir}}.",
      "i" = "Run {.fn cf_download} first."
    ))
  }

  if (!confirm_overwrite(parquet_dir, list.files(parquet_dir), overwrite)) {
    return(invisible(NULL))
  }
  dir.create(parquet_dir, showWarnings = FALSE, recursive = TRUE)
  unlink(list.files(
    parquet_dir,
    "\\.parquet$",
    full.names = TRUE,
    ignore.case = TRUE
  ))

  names <- sub("\\.csv$", ".parquet", basename(csvs), ignore.case = TRUE)
  parquets <- file.path(parquet_dir, names)
  for (i in cli::cli_progress_along(csvs, "Converting to Parquet")) {
    csv_to_parquet(csvs[[i]], parquets[[i]])
  }

  txts <- list.files(raw_dir, "\\.txt$", full.names = TRUE, ignore.case = TRUE)
  # There's nothing to copy if both folders are the same.
  if (normalizePath(raw_dir) == normalizePath(parquet_dir)) {
    txts <- character()
  }
  copied <- file.copy(
    txts,
    file.path(parquet_dir, basename(txts)),
    overwrite = TRUE
  )
  if (!all(copied)) {
    cli::cli_abort(
      "Can't copy {.file {basename(txts)[!copied]}} to {.path {parquet_dir}}."
    )
  }

  cli::cli_inform(c(
    "v" = "Converted {length(csvs)} file{?s} to {.path {parquet_dir}}.",
    "v" = if (length(txts) > 0) "Copied {length(txts)} {.file .txt} file{?s}."
  ))
  invisible(parquets)
}

csv_to_parquet <- function(csv, parquet) {
  header <- names(readr::read_csv(
    csv,
    n_max = 0,
    col_types = readr::cols(.default = "c")
  ))
  is_id <- grepl("Id$", header) | header == "reportInfoIdent"

  types <- rep(list(readr::col_character()), length(header))
  types[grepl("Dt$", header)] <- list(readr::col_date("%Y%m%d"))
  types[grepl("Amount$", header) | is_id] <- list(readr::col_double())
  names(types) <- header

  data <- suppressWarnings(readr::read_csv(
    csv,
    col_types = do.call(readr::cols, types),
    # A bare "NA" could be real text, such as someone's initials.
    na = "",
    lazy = FALSE,
    # vroom can miscount rows with embedded newlines when multithreaded.
    num_threads = 1,
    progress = FALSE
  ))
  problems <- nrow(readr::problems(data))
  if (problems > 0) {
    cli::cli_warn(
      "{.file {basename(csv)}} had {problems} parsing problem{?s}; values that
       couldn't be read are missing."
    )
  }

  # nanoparquet would otherwise store these whole numbers as doubles.
  ids <- rep(list("INT64"), sum(is_id))
  names(ids) <- header[is_id]
  nanoparquet::write_parquet(
    data,
    parquet,
    schema = do.call(nanoparquet::parquet_schema, ids),
    compression = "zstd"
  )
}
