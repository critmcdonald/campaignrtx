quiet_gitignore <- function(...) suppressMessages(cf_gitignore(...))

local_gitignore <- function(text, env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), ".gitignore")
  cat(text, file = path)
  path
}

test_that("adds only the missing folders and keeps existing lines", {
  path <- local_gitignore(".DS_Store\ndata-cf-raw/\n")
  expect_message(cf_gitignore(path), "Added")
  expect_equal(
    readLines(path),
    c(".DS_Store", "data-cf-raw/", "data-cf-parquet/")
  )
})

test_that("starts a new line if the file doesn't end with one", {
  path <- local_gitignore(".DS_Store")
  quiet_gitignore(path)
  expect_equal(
    readLines(path),
    c(".DS_Store", "data-cf-raw/", "data-cf-parquet/")
  )
})

test_that("handles an empty file", {
  path <- local_gitignore("")
  quiet_gitignore(path)
  expect_equal(readLines(path), c("data-cf-raw/", "data-cf-parquet/"))
})

test_that("recognizes other ways of ignoring the folders", {
  text <- "/data-cf-raw\r\ndata-cf-parquet/*  \r\n"
  path <- local_gitignore(text)
  before <- readBin(path, "raw", 100)
  expect_message(cf_gitignore(path), "already")
  expect_equal(readBin(path, "raw", 100), before)
})

test_that("doesn't mistake comments, negations, or similar names", {
  path <- local_gitignore("# data-cf-raw/\n!data-cf-raw/\ndata-cf-parquet-2/\n")
  quiet_gitignore(path)
  expect_equal(readLines(path)[4:5], c("data-cf-raw/", "data-cf-parquet/"))
})

test_that("asks before creating a file", {
  path <- file.path(withr::local_tempdir(), ".gitignore")
  rlang::local_interactive(TRUE)

  local_mocked_bindings(ask_yes_no = function(...) FALSE)
  expect_null(quiet_gitignore(path))
  expect_false(file.exists(path))

  local_mocked_bindings(ask_yes_no = function(...) TRUE)
  expect_equal(quiet_gitignore(path), path)
  expect_equal(
    readLines(path),
    c(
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
  )
})

test_that("errors rather than creating a file without permission", {
  path <- file.path(withr::local_tempdir(), ".gitignore")
  rlang::local_interactive(FALSE)
  expect_error(cf_gitignore(path), "doesn't exist")
  expect_false(file.exists(path))
})
