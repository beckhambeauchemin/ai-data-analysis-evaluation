# Independent toy-data test from STAT 133 Project 6.
# The calculation is adapted from an AI assistant's tool call.
# The toy input and expected results are my verification, not AI-generated.

library(dplyr)
library(tibble)
library(testthat)

agent_fuel_totals <- function(df) {
  ct26 <- filter(df, `Data Year` == 2026)
  tot <- sum(ct26$`Number of Vehicles`)
  ct26 |>
    group_by(FUEL_TYPE) |>
    summarise(`2026 YTD` = sum(`Number of Vehicles`), .groups = "drop") |>
    arrange(desc(`2026 YTD`)) |>
    mutate(Share = `2026 YTD` / tot)
}

toy <- tibble(
  `Data Year` = c(2026, 2026, 2026, 2025),
  Quarter = c(1, 1, 2, 4),
  COUNTY = "Alameda",
  FUEL_TYPE = c("PHEV", "PHEV", "Electric", "Hydrogen"),
  MAKE = "Toyota",
  MODEL = "Test",
  `Number of Vehicles` = c(4, 7, 5, 9)
)

expected <- tibble(
  FUEL_TYPE = c("PHEV", "Electric"),
  `2026 YTD` = c(11, 5),
  Share = c(11 / 16, 5 / 16)
)

expect_equal(agent_fuel_totals(toy), expected)
cat("PASS: agent's pipeline matched the independently calculated toy-data totals.\n")
