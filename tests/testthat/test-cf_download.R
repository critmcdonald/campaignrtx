quiet_download <- function(...) suppressMessages(cf_download(...))

test_that("creates the folder, unzips, and deletes the zip", {
  url <- local_zip_url(list(new.csv = "a", ReadMe.txt = "hi"))
  dir <- file.path(withr::local_tempdir(), "nested", "raw")

  paths <- quiet_download(dir, url = url)

  expect_setequal(list.files(dir), c("new.csv", "ReadMe.txt"))
  expect_true(all(file.exists(paths)))
})

test_that("replaces only old csv and txt files", {
  url <- local_zip_url(list(new.csv = "a"))
  dir <- withr::local_tempdir()
  file.create(file.path(dir, c("old.csv", "OLD.TXT", "keep.md")))

  quiet_download(dir, overwrite = TRUE, url = url)

  expect_setequal(list.files(dir), c("new.csv", "keep.md"))
})

test_that("asks before replacing files", {
  url <- local_zip_url(list(new.csv = "a"))
  dir <- withr::local_tempdir()
  file.create(file.path(dir, "old.csv"))
  rlang::local_interactive(TRUE)

  local_mocked_bindings(ask_yes_no = function(...) FALSE)
  expect_null(quiet_download(dir, url = url))
  expect_equal(list.files(dir), "old.csv")

  local_mocked_bindings(ask_yes_no = function(...) TRUE)
  capture.output(quiet_download(dir, url = url), type = "message")
  expect_equal(list.files(dir), "new.csv")
})

test_that("errors rather than replacing files without permission", {
  url <- local_zip_url(list(new.csv = "a"))
  dir <- withr::local_tempdir()
  file.create(file.path(dir, "old.csv"))
  rlang::local_interactive(FALSE)

  expect_error(cf_download(dir, url = url), "already contains 1 file")
  expect_error(cf_download(dir, FALSE, url = url), "already contains 1 file")
  expect_error(cf_download(dir, "yes", url = url), "must be")
  expect_equal(list.files(dir), "old.csv")
})

test_that("checks disk space before doing anything", {
  url <- local_zip_url(list(new.csv = "a"))
  dir <- file.path(withr::local_tempdir(), "raw")
  local_mocked_bindings(disk_available = function(...) 1)

  expect_error(cf_download(dir, url = url), "Not enough disk space")
  expect_false(dir.exists(dir))
})

test_that("keeps old files if the real unzipped size won't fit", {
  url <- local_zip_url(list(new.csv = strrep("a", 1e6)))
  dir <- withr::local_tempdir()
  file.create(file.path(dir, "old.csv"))
  local_mocked_bindings(disk_available = function(...) 5e5)

  expect_error(
    quiet_download(dir, overwrite = TRUE, url = url),
    "Not enough disk space"
  )
  expect_equal(list.files(dir), "old.csv")
})

test_that("keeps old files if the download is not a zip", {
  bad <- withr::local_tempfile(lines = "not a zip")
  dir <- withr::local_tempdir()
  file.create(file.path(dir, "old.csv"))

  expect_error(quiet_download(
    dir,
    overwrite = TRUE,
    url = paste0("file://", normalizePath(bad, winslash = "/"))
  ))
  expect_equal(list.files(dir), "old.csv")
})

test_that("disk_available() works for folders that don't exist yet", {
  dir <- file.path(withr::local_tempdir(), "a", "b")
  expect_gt(disk_available(dir), 0)
})
