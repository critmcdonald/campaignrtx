# A file:// URL to a small zip, so tests never touch the network.
local_zip_url <- function(files, env = parent.frame()) {
  src <- withr::local_tempdir(.local_envir = env)
  for (name in names(files)) {
    writeLines(files[[name]], file.path(src, name))
  }
  zip_path <- withr::local_tempfile(fileext = ".zip", .local_envir = env)
  zip::zip(zip_path, names(files), root = src)
  paste0("file://", normalizePath(zip_path, winslash = "/"))
}
