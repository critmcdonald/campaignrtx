quiet_parquet <- function(...) suppressMessages(cf_parquet(...))

local_raw <- function(..., env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  files <- list(...)
  for (name in names(files)) {
    writeLines(files[[name]], file.path(dir, name))
  }
  dir
}

test_that("converts every csv with types from the record layout", {
  raw <- local_raw(
    a.csv = c(
      "reportInfoIdent,filerIdent,receivedDt,loanAmount,loanInfoId,name",
      '100000001,00012345,20240131,10.50,99999999999,"Smith, ""Al""\nJr"',
      "100000002,00000001,,,,NA"
    ),
    b.CSV = c("filerIdent", "00000001"),
    ReadMe.txt = "ignored"
  )
  out <- file.path(withr::local_tempdir(), "parquet")

  paths <- quiet_parquet(raw, out)

  expect_equal(basename(paths), c("a.parquet", "b.parquet"))
  a <- nanoparquet::read_parquet(paths[[1]])
  expect_equal(a$reportInfoIdent, c(100000001, 100000002))
  expect_equal(a$filerIdent, c("00012345", "00000001"))
  expect_equal(a$receivedDt, as.Date(c("2024-01-31", NA)))
  expect_equal(a$loanAmount, c(10.5, NA))
  expect_equal(a$loanInfoId, c(99999999999, NA))
  expect_equal(a$name, c('Smith, "Al"\nJr', "NA"))

  schema <- nanoparquet::read_parquet_schema(paths[[1]])
  expect_equal(schema$type[schema$name == "loanInfoId"], "INT64")
})

test_that("handles a csv with a header and no rows", {
  raw <- local_raw(a.csv = "filerIdent,receivedDt")
  out <- withr::local_tempdir()
  quiet_parquet(raw, out)
  a <- nanoparquet::read_parquet(file.path(out, "a.parquet"))
  expect_equal(dim(a), c(0, 2))
})

test_that("warns about values it can't read", {
  raw <- local_raw(a.csv = c("receivedDt", "notadate"))
  expect_warning(
    quiet_parquet(raw, withr::local_tempdir()),
    "1 parsing problem"
  )
})

test_that("removes old parquet files when overwriting", {
  raw <- local_raw(a.csv = c("x", "1"))
  out <- withr::local_tempdir()
  file.create(file.path(out, c("old.parquet", "keep.md")))
  rlang::local_interactive(FALSE)

  expect_error(cf_parquet(raw, out), "already contains 2 files")
  quiet_parquet(raw, out, overwrite = TRUE)
  expect_setequal(list.files(out), c("a.parquet", "keep.md"))
})

test_that("changes nothing if the user declines", {
  raw <- local_raw(a.csv = c("x", "1"))
  out <- withr::local_tempdir()
  file.create(file.path(out, "old.parquet"))
  rlang::local_interactive(TRUE)
  local_mocked_bindings(ask_yes_no = function(...) FALSE)

  expect_null(quiet_parquet(raw, out))
  expect_equal(list.files(out), "old.parquet")
})

test_that("errors before removing anything if there are no csv files", {
  out <- withr::local_tempdir()
  file.create(file.path(out, "old.parquet"))
  expect_error(
    cf_parquet(withr::local_tempdir(), out, overwrite = TRUE),
    "No .*csv.* files found"
  )
  expect_equal(list.files(out), "old.parquet")
})
