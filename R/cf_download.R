#' Download the Texas campaign finance database
#'
#' Downloads the Texas Ethics Commission's
#' [campaign finance database](https://www.ethics.texas.gov/data-reports/campaign-finance/downloadable-database/)
#' and unzips it into `dir`. The database is updated nightly.
#'
#' Free disk space is checked before anything else happens. The unzipped size
#' is estimated at first, then checked again using the real size once the zip
#' file has been downloaded. Existing `.csv` and `.txt` files in `dir` are
#' removed only after the new zip file has downloaded successfully.
#'
#' @param dir Folder to hold the raw files. Created if it doesn't exist.
#' @param overwrite What to do if `dir` already contains files. `NULL`, the
#'   default, asks. `TRUE` replaces them without asking, and `FALSE` stops
#'   without changing them. Use `TRUE` or `FALSE` in non-interactive scripts.
#' @param url Address of the zip file.
#'
#' @returns The paths of the unzipped files, invisibly, or `NULL` if you choose
#'   not to replace existing files.
#' @export
#' @examples
#' \dontrun{
#' cf_download()
#' }
cf_download <- function(
  dir = "data-cf-raw",
  overwrite = NULL,
  url = "https://prd.tecprd.ethicsefile.com/public/cf/public/TEC_CF_CSV.zip"
) {
  check_overwrite(overwrite)

  zip_size <- remote_size(url)
  # Old files are deleted before unzipping, so their space is reusable then,
  # but not while the zip is still downloading.
  reclaimable <- sum(file.size(raw_files(dir)))
  check_disk_space(
    dir,
    max(zip_size, zip_size * (1 + unzip_ratio) - reclaimable)
  )

  if (!confirm_overwrite(dir, list.files(dir), overwrite)) {
    return(invisible(NULL))
  }
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)

  zip_path <- tempfile("TEC_CF_CSV-", tmpdir = dir, fileext = ".zip")
  on.exit(unlink(zip_path), add = TRUE)
  cli::cli_inform("Downloading {format_gb(zip_size)} to {.path {dir}}.")
  curl::curl_download(url, zip_path, quiet = !rlang::is_interactive())

  # Also proves the zip is readable before any old files are deleted.
  contents <- zip::zip_list(zip_path)
  check_disk_space(dir, sum(contents$uncompressed_size) - reclaimable)

  unlink(raw_files(dir))
  cli::cli_inform("Unzipping {nrow(contents)} file{?s}.")
  zip::unzip(zip_path, exdir = dir)

  cli::cli_inform(c("v" = "Raw files are in {.path {dir}}."))
  invisible(file.path(dir, contents$filename))
}

# Unzipped size as a multiple of zipped size, rounded up from the real archive.
unzip_ratio <- 10

raw_files <- function(dir) {
  list.files(dir, "\\.(csv|txt)$", full.names = TRUE, ignore.case = TRUE)
}

remote_size <- function(url) {
  response <- curl::curl_fetch_memory(url, curl::new_handle(nobody = TRUE))
  if (response$status_code >= 400) {
    cli::cli_abort(
      "Can't reach {.url {url}} (HTTP status {response$status_code})."
    )
  }
  headers <- curl::parse_headers_list(response$headers)
  size <- as.numeric(headers[["content-length"]] %||% NA)
  # The archive has typically been 1 to 2 GB.
  if (is.na(size)) 2e9 else size
}
