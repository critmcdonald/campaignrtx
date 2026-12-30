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
    ReadMe.txt = "not converted"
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

test_that("copies txt files, replacing old copies", {
  raw <- local_raw(a.csv = c("x", "1"), ReadMe.txt = "new", B.TXT = "b")
  out <- withr::local_tempdir()
  writeLines("old", file.path(out, "ReadMe.txt"))
  file.create(file.path(out, "mine.txt"))

  paths <- quiet_parquet(raw, out, overwrite = TRUE)

  expect_equal(basename(paths), "a.parquet")
  expect_setequal(
    list.files(out),
    c("a.parquet", "B.TXT", "mine.txt", "ReadMe.txt")
  )
  expect_equal(readLines(file.path(out, "ReadMe.txt")), "new")
  expect_true(file.exists(file.path(raw, "ReadMe.txt")))
})

test_that("leaves txt files alone if both folders are the same", {
  raw <- local_raw(a.csv = c("x", "1"), ReadMe.txt = "hi")
  quiet_parquet(raw, raw, overwrite = TRUE)
  expect_equal(readLines(file.path(raw, "ReadMe.txt")), "hi")
})

test_that("errors if a txt file can't be copied", {
  raw <- local_raw(a.csv = c("x", "1"), ReadMe.txt = "hi", b.txt = "b")
  out <- withr::local_tempdir()
  # A folder of the same name blocks the copy, but only when file.copy() is
  # given several files. It would copy a single file into the folder.
  dir.create(file.path(out, "ReadMe.txt"))
  expect_error(
    suppressWarnings(quiet_parquet(raw, out, overwrite = TRUE)),
    "Can't copy"
  )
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
