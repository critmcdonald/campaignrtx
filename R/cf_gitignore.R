#' Keep the campaign finance data out of Git
#'
#' Makes sure `data-cf-raw` and `data-cf-parquet`, the default folders used by
#' [cf_download()] and [cf_parquet()], are listed in a `.gitignore` file. The
#' data files are too large to commit.
#'
#' Missing folders are added to the end of the file, and existing lines are not
#' changed. If there is no `.gitignore` file, you are asked whether to create
#' one. The new file also ignores common R, Quarto, and operating system files.
#'
#' @param path Path of the `.gitignore` file.
#'
#' @returns `path`, invisibly, or `NULL` if you choose not to create the file.
#' @export
#' @examples
#' \dontrun{
#' cf_gitignore()
#' }
cf_gitignore <- function(path = ".gitignore") {
  if (!file.exists(path)) {
    return(invisible(create_gitignore(path)))
  }

  lines <- readLines(path, warn = FALSE)
  folders <- c("data-cf-raw", "data-cf-parquet")
  # The same folder can be written as name, name/, /name, name/*, or name/**.
  patterns <- paste0("^/?", folders, "(/\\*{0,2})?\\s*$")
  found <- vapply(patterns, \(x) any(grepl(x, lines)), logical(1))
  if (all(found)) {
    cli::cli_inform("{.path {path}} already ignores the data folders.")
    return(invisible(path))
  }

  missing <- paste0(folders[!found], "/")
  # Otherwise the first folder would be joined to an unfinished last line.
  start <- if (ends_with_newline(path)) "" else "\n"
  cat(start, paste0(missing, "\n"), file = path, sep = "", append = TRUE)
  cli::cli_inform(c("v" = "Added {.file {missing}} to {.path {path}}."))
  invisible(path)
}

create_gitignore <- function(path, call = rlang::caller_env()) {
  if (!rlang::is_interactive()) {
    cli::cli_abort(
      c(
        "{.path {path}} doesn't exist.",
        "i" = "Run {.fn cf_gitignore} interactively to create it."
      ),
      call = call
    )
  }
  cli::cli_inform(c("!" = "{.path {path}} doesn't exist."))
  if (!ask_yes_no("Create it?")) {
    cli::cli_inform("Stopped. No file was created.")
    return(NULL)
  }
  writeLines(gitignore_template, path)
  cli::cli_inform(c("v" = "Created {.path {path}}."))
  path
}

gitignore_template <- c(
  ".Rproj.user",
  ".Rhistory",
  ".RData",
  ".httr-oauth",
  ".quarto",
  "data-cf-raw/",
  "data-cf-parquet/",
  ".DS_Store",
  "Thumbs.db"
)

# TRUE for an empty file, which has no unfinished line either.
ends_with_newline <- function(path) {
  bytes <- readBin(path, "raw", file.size(path))
  length(bytes) == 0 || bytes[[length(bytes)]] == as.raw(10)
}
