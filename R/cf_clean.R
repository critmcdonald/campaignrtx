#' Remove the raw campaign finance files
#'
#' Deletes the folder created by [cf_download()] to free up disk space. The
#' Parquet files made by [cf_parquet()] are not affected.
#'
#' You are not asked to confirm, because the raw files can be downloaded again.
#' Only `.csv` and `.txt` files, and zip files left behind by an interrupted
#' download, are deleted. If `dir` contains anything else, the folder and those
#' other items are kept.
#'
#' @param dir Folder of raw files, as created by [cf_download()].
#'
#' @returns The paths of the deleted files, invisibly.
#' @export
#' @examples
#' \dontrun{
#' cf_download()
#' cf_parquet()
#' cf_clean()
#' }
cf_clean <- function(dir = "data-cf-raw") {
  if (!dir.exists(dir)) {
    cli::cli_inform("Nothing to remove: {.path {dir}} doesn't exist.")
    return(invisible(character()))
  }

  files <- c(
    raw_files(dir),
    list.files(dir, "^TEC_CF_CSV-.*\\.zip$", full.names = TRUE)
  )
  unlink(files)
  stuck <- files[file.exists(files)]
  if (length(stuck) > 0) {
    cli::cli_abort("Can't remove {length(stuck)} file{?s} from {.path {dir}}.")
  }

  # macOS adds .DS_Store by itself, so it shouldn't keep the folder around.
  others <- setdiff(
    list.files(dir, all.files = TRUE, no.. = TRUE),
    ".DS_Store"
  )
  if (length(others) > 0) {
    cli::cli_inform(c(
      "v" = "Removed {length(files)} raw file{?s} from {.path {dir}}.",
      "i" = "Kept the folder because it contains {length(others)} other
             item{?s}."
    ))
    return(invisible(files))
  }

  if (unlink(dir, recursive = TRUE) != 0) {
    cli::cli_abort("Can't remove {.path {dir}}.")
  }
  cli::cli_inform(c("v" = "Removed {.path {dir}}."))
  invisible(files)
}
