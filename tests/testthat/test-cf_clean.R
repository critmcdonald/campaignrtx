quiet_clean <- function(...) suppressMessages(cf_clean(...))

local_raw_dir <- function(files, env = parent.frame()) {
  dir <- file.path(withr::local_tempdir(.local_envir = env), "raw")
  dir.create(dir)
  file.create(file.path(dir, files))
  dir
}

test_that("removes the raw files and the folder", {
  dir <- local_raw_dir(c(
    "a.csv",
    "B.TXT",
    "TEC_CF_CSV-123abc.zip",
    ".DS_Store"
  ))

  expect_message(paths <- cf_clean(dir), "Removed")

  expect_false(dir.exists(dir))
  expect_setequal(basename(paths), c("a.csv", "B.TXT", "TEC_CF_CSV-123abc.zip"))
})

test_that("keeps the folder if it holds anything else", {
  dir <- local_raw_dir(c("a.csv", "keep.md", "other.zip"))
  dir.create(file.path(dir, "sub"))

  expect_message(cf_clean(dir), "3 other items")

  expect_setequal(list.files(dir), c("keep.md", "other.zip", "sub"))
})

test_that("does nothing if the folder doesn't exist", {
  dir <- file.path(withr::local_tempdir(), "raw")
  expect_message(paths <- cf_clean(dir), "doesn't exist")
  expect_equal(paths, character())
})

test_that("errors if files can't be removed", {
  dir <- local_raw_dir("a.csv")
  local_mocked_bindings(raw_files = function(dir) file.path(dir, "stuck.csv"))
  # unlink() won't remove a folder unless it's recursive.
  dir.create(file.path(dir, "stuck.csv"))

  expect_error(quiet_clean(dir), "Can't remove 1 file")
  expect_true(dir.exists(dir))
})
