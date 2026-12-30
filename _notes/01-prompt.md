CampaignRtx prompt

I want to build an R package that updates and processes Texas Campaign Finance database data, which can be found at the link "Downloadable Database ZIP File" on [this page](https://www.ethics.texas.gov/data-reports/campaign-finance/downloadable-database/).

I want to build the following functions:

- `cf_download()`: This should check for the data-cf-raw folder and create it if it doesn't exist. If it does exist and there are files in side, provide a prompt that asks if the user wants to replace existing files with new ones. If no, then abort. If yes,Download the .zip at the link above into the data-cf-raw folder. Once the files is downloaded, remove any old .csv or .txt files in that folder, then unzip the downloaded file and delete the original .zip file. If there is not enough disc space to download or unzip the file (it is typically 2 GB zipped and 10 GB unzipped), then provide a warning and abort. It would be great to make this disc space check first before anything else, if possible.
- `cf_parquet()`: This function should take all the `.csv` files in data-cf-raw and processes them as parquet files into a directory called data-cf-parquet. Check first if there are files there and provide a warning if so with options to abort or overwrite. Make sure to clean out the old files first. Try to do this with the nanoparquet package, but not if it is problematic.



