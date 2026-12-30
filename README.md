# campaignrtx

campaignrtx downloads the Texas Ethics Commission's
[campaign finance database](https://www.ethics.texas.gov/data-reports/campaign-finance/downloadable-database/)
and converts its files to [Parquet](https://parquet.apache.org/), which is
smaller and faster to work with than the original CSV files.

## Installation

Install the package from GitHub with [pak](https://pak.r-lib.org/):

```r
# install.packages("pak")
pak::pak("critmcdonald/campaignrtx")
```

### While the repository is private

You need access to the repository and a GitHub personal access token saved on
your computer. If you don't have a token set up:

```r
# install.packages(c("usethis", "gitcreds"))
usethis::create_github_token() # opens GitHub to create a token
gitcreds::gitcreds_set()       # paste the token here to save it
```

Then install the package as shown above.

## Usage

```r
library(campaignrtx)

cf_download() # get the raw files
cf_parquet()  # convert them to Parquet
cf_clean()    # optional: delete the raw files
```

Folders are created in your working directory unless you choose others. The raw
files take up about 9 GB and the Parquet files about 2 GB, so make sure you have
room for both.

To update the data, run the functions again. The database is updated nightly.

### `cf_download()`

Downloads the database and unzips it into `data-cf-raw`. It checks that you have
enough disk space first, and deletes old raw files only after the new download
succeeds.

### `cf_parquet()`

Converts each `.csv` file in `data-cf-raw` to a Parquet file in
`data-cf-parquet`, and copies over the `.txt` documentation files. Dates,
amounts and most IDs get suitable column types. Everything else is text,
including `filerIdent`, which has leading zeros.

### `cf_clean()`

Deletes `data-cf-raw` to free up disk space, **without asking first**. Your
Parquet files are not affected. If the folder contains anything other than raw
files, the folder and those other items are kept.

### `cf_gitignore()`

If your project uses Git, run this once before committing. It adds `data-cf-raw`
and `data-cf-parquet` to your `.gitignore` file if they aren't already there. If
there is no `.gitignore` file, it asks whether to create one.

### Replacing existing files

If their destination folder already contains files, `cf_download()` and
`cf_parquet()` ask before replacing them. In a script that runs
non-interactively, use `overwrite = TRUE` to replace them:

```r
cf_download(overwrite = TRUE)
cf_parquet(overwrite = TRUE)
```

## Examples

The [`quarto`](quarto) folder has notebooks that use the Parquet files:

- [Read a file with nanoparquet](quarto/01-nanoparquet.qmd)
- [Query contributions with DuckDB](quarto/02-duckdb-contribs.qmd)

## License

MIT
