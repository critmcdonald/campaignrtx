`%||%` <- rlang::`%||%`

check_overwrite <- function(overwrite, call = rlang::caller_env()) {
  if (!is.null(overwrite) && !rlang::is_bool(overwrite)) {
    cli::cli_abort(
      "{.arg overwrite} must be {.code NULL}, {.code TRUE}, or {.code FALSE}.",
      call = call
    )
  }
}

# Returns TRUE if it's fine to go ahead, FALSE if the user declines.
confirm_overwrite <- function(
  dir,
  files,
  overwrite,
  call = rlang::caller_env()
) {
  if (length(files) == 0 || isTRUE(overwrite)) {
    return(TRUE)
  }
  if (isFALSE(overwrite) || !rlang::is_interactive()) {
    cli::cli_abort(
      c(
        "{.path {dir}} already contains {length(files)} file{?s}.",
        "i" = "Use {.code overwrite = TRUE} to replace {cli::qty(files)}{?it/them}."
      ),
      call = call
    )
  }
  cli::cli_inform(c(
    "!" = "{.path {dir}} already contains {length(files)} file{?s}."
  ))
  if (ask_yes_no("Replace existing files with new ones?")) {
    return(TRUE)
  }
  cli::cli_inform("Stopped. No files were changed.")
  FALSE
}

ask_yes_no <- function(question) {
  utils::menu(c("Yes", "No"), title = question) == 1
}

check_disk_space <- function(dir, needed, call = rlang::caller_env()) {
  available <- disk_available(dir)
  if (available < needed) {
    cli::cli_abort(
      c(
        "Not enough disk space for {.path {dir}}.",
        "x" = "About {format_gb(needed)} is needed, but only
               {format_gb(available)} is available."
      ),
      call = call
    )
  }
}

disk_available <- function(dir) {
  # The folder may not exist yet, so ask about its nearest existing parent.
  path <- normalizePath(dir, mustWork = FALSE)
  while (!dir.exists(path) && dirname(path) != path) {
    path <- dirname(path)
  }
  ps::ps_disk_usage(path)$available
}

format_gb <- function(bytes) {
  paste(format(round(bytes / 1e9, 1), nsmall = 1), "GB")
}
