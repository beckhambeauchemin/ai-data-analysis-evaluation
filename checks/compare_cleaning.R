# Comparison adapted from the user's original Project 6, Part 6.
# Run from the repository root. The large inputs are not distributed publicly.
# Usage:
# Rscript checks/compare_cleaning.R my-clean.csv ai-clean.csv official-results.xlsx

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 3L || !all(file.exists(args))) {
  stop("Supply three existing files: my-clean.csv ai-clean.csv official-results.xlsx")
}
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(readxl)
  library(tibble)
})

my_clean <- read_csv(args[1], show_col_types = FALSE)
ai_clean <- read_csv(args[2], show_col_types = FALSE)
official <- read_excel(args[3], col_names = FALSE)

district_rows <- which(grepl("Congressional District", official$...1))
stopifnot(length(district_rows) == 52)

official_totals <- tibble()
for (i in 1:52) {
  start <- district_rows[i]
  end <- which(official$...1 == "District Totals" &
                 seq_len(nrow(official)) > start)[1]
  official_totals <- bind_rows(official_totals, tibble(
    CDDIST = i,
    official_votes = as.numeric(official$...2[end]) +
                     as.numeric(official$...3[end])
  ))
}

district_totals <- function(data) {
  data |>
    filter(CDDIST %in% 1:52) |>
    group_by(CDDIST) |>
    summarise(votes = sum(CNGDEM01, CNGDEM02, CNGIND01,
                          CNGREP01, CNGREP02, na.rm = TRUE),
              .groups = "drop")
}

comparison <- official_totals |>
  left_join(rename(district_totals(my_clean), my_votes = votes),
            by = "CDDIST") |>
  left_join(rename(district_totals(ai_clean), ai_votes = votes),
            by = "CDDIST") |>
  mutate(my_error = official_votes - my_votes,
         ai_error = official_votes - ai_votes)

print(tibble(
  Dataset = c("Project 4", "Posit Assistant"),
  Rows = c(nrow(my_clean), nrow(ai_clean)),
  Columns = c(ncol(my_clean), ncol(ai_clean)),
  Total_Votes = c(sum(comparison$my_votes), sum(comparison$ai_votes)),
  Mean_Absolute_Error = c(mean(abs(comparison$my_error)),
                          mean(abs(comparison$ai_error))),
  Max_Absolute_Error = c(max(abs(comparison$my_error)),
                         max(abs(comparison$ai_error)))
))
cat("Different district totals:", sum(comparison$my_votes != comparison$ai_votes),
    "of", nrow(comparison), "\n")
