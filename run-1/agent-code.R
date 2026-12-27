# Captured code produced by the AI assistant during the original project.
# Not a complete standalone script; retained as evidence of the model’s process.
# agent-code.R: code Posit Assistant (qwen3) ran in run-1/, in order.
# Calls 7 and 20 were declined; calls 14 and 16 failed schema validation and never ran, so they are omitted.
# Later calls depend on objects created earlier in the same R session (p, ct, ct26).

# ---- Call 1 (bash): List workspace and data directory ----
# shell command:
# ls -la [local STAT 133 project directory]/run-1 && echo "---DATA---" && ls -la [local STAT 133 project directory]/run-1/data

# ---- Call 2 (executeCode): List sheet names in the Excel file ----
library(readxl)
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
excel_sheets(p)

# ---- Call 3 (executeCode): Read Readme sheet as raw text ----
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
rd <- read_excel(p, sheet = "Readme", col_names = FALSE)
dim(rd)
as.character(rd[[1]])

# ---- Call 4 (executeCode): Inspect top rows of County sheet ----
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
raw <- read_excel(p, sheet = "County", col_names = FALSE, n_max = 15)
dim(raw)
library(tibble)
as_tibble(lapply(raw, function(x) x[1:15]))

# ---- Call 5 (executeCode): Load County sheet fully and summarize key columns ----
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
ct <- read_excel(p, sheet = "County")
dim(ct)
str(ct)
cat("--- unique FUEL_TYPE ---\n")
print(table(ct$FUEL_TYPE, useNA = "ifany"))
cat("--- unique years x quarters ---\n")
print(table(ct$`Data Year`, ct$Quarter, useNA = "ifany"))

# ---- Call 6 (bash): List whole project tree ----
# shell command:
# ls -laR [local STAT 133 project directory] | head -100

# ---- Call 8 (executeCode): Check for hidden sheets in workbook ----
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
# hidden/visible sheet status straight from the workbook xml
td <- tempfile(fileext = ".zip"); file.copy(p, td, overwrite = TRUE)
zz <- unzip(td, exdir = "xlsx"); list.files("xlsx/xl", recursive = TRUE)
wb <- readLines("xlsx/xl/workbook.xml", warn = FALSE)
cat(gregexpr("state=\"[a-z]+\"", wb[1])[[1]], "\n")
regmatches(wb[1], gregexpr('<sheet [^>]*/>', wb[[1]]))[[1]]

# ---- Call 9 (bash): Extract sheet tags from workbook.xml ----
# shell command:
# cd [local STAT 133 project directory]/run-1 && python3 - <<'EOF'
# import re
# wb = open('xlsx/xl/workbook.xml').read()
# print(re.findall(r'<sheet[^>]*>', wb))
# EOF

# ---- Call 10 (executeCode): Inspect ZIP sheet columns for a total-vehicle denominator ----
p <- "data/New_ZEV_Sales_Last_updated_07-17-2026_ada.xlsx"
z <- read_excel(p, sheet = "ZIP")
str(z)
cat("--- ZIP cols check for any non-ZEV / total columns ---\n")
print(names(z))
cat("--- ZIP FUEL_TYPE ---\n"); print(table(z$FUEL_TYPE, useNA="ifany"))

# ---- Call 11 (executeCode): Compute 2026 YTD ZEV totals overall and by fuel type ----
library(dplyr)
ct26 <- filter(ct, `Data Year` == 2026)
cat("rows:", nrow(ct26), "| quarters present:", paste(sort(unique(ct26$Quarter)), collapse=", "), "\n")
cat("NA check:", sum(is.na(ct26$`Number of Vehicles`)), "NA counts;",
    sum(ct26$`Number of Vehicles` <= 0), "non-positive\n")
cat("duplicate key rows:", nrow(ct26) - n_distinct(ct26, Quarter, COUNTY, FUEL_TYPE, MAKE, MODEL), "\n\n")

# Q1 totals
tot <- sum(ct26$`Number of Vehicles`)
byfuel <- ct26 |> count(FUEL_TYPE, wt = `Number of Vehicles`, name = "Vehicles") |>
  arrange(desc(Vehicles)) |> mutate(share = Vehicles / tot)
print(byfuel); cat("\nTOTAL 2026 YTD:", tot, "\n")

# ---- Call 12 (executeCode): Check column names and per-quarter 2026 totals ----
names(ct26)
cat("---- per-quarter totals ----\n")
ct26 |> group_by(Quarter) |>
  summarise(Vehicles = sum(`Number of Vehicles`), .groups = "drop")

# ---- Call 13 (executeCode): Fuel-type breakdown and quarterly detail for 2026 YTD ----
# "2026 so far" = Q1 + Q2 (data as of June 30, 2026)
tot <- sum(ct26$`Number of Vehicles`)

tab <- ct26 |>
  group_by(FUEL_TYPE) |>
  summarise(`2026 YTD` = sum(`Number of Vehicles`), .groups = "drop") |>
  arrange(desc(`2026 YTD`)) |>
  mutate(Share = `2026 YTD` / tot)

print(tab)
cat("\nTOTAL new ZEV, 2026 YTD (Q1+Q2):", tot, "\n")
cat("check sums:", sum(tab$`2026 YTD`) == tot, "| shares:", sum(tab$Share), "\n")

cat("\n---- by quarter x fuel ----\n")
ct26 |> group_by(Quarter, FUEL_TYPE) |>
  summarise(Vehicles = sum(`Number of Vehicles`), .groups = "drop") |>
  tidyr::pivot_wider(names_from = FUEL_TYPE, values_from = Vehicles)

# ---- Call 15 (executeCode): Check for denominator columns, county coverage, and 2026 makes ----
# Q2: is there ANY non-ZEV / total-light-duty denominator, or a duty-class column?
cat("distinct FUEL_TYPE in whole County sheet:", paste(sort(unique(ct$FUEL_TYPE)), collapse=" | "), "\n")
cat("any column names mentioning total/light/duty/vehicle class:\n")
print(names(read_excel(p, sheet="County", n_max=1)))
cat("\ncounty values, 2026:", dplyr::n_distinct(ct26$COUNTY), "\n")
print(sort(unique(ct26$COUNTY))[1:5])
cat("non-CA-looking counties:\n"); print(setdiff(unique(ct$COUNTY), character(0)) |> grep("Out|Unknown|Other", x=_, value=TRUE))
cat("\n---- 2026 YTD by make (top 15) ----\n")
ct26 |> group_by(MAKE) |> summarise(V=sum(`Number of Vehicles`), .groups="drop") |> arrange(desc(V)) |> head(15)

# ---- Call 17 (executeCode): Quantify Out Of State registrations in 2026 YTD ----
oos <- ct26 |> group_by(`Out Of State` = COUNTY == "Out Of State") |>
  summarise(V = sum(`Number of Vehicles`), .groups = "drop")
print(oos)
t_in <- sum(ct26$`Number of Vehicles`) - oos$V[oos$`Out Of State`]
cat("CA-resident ZEV only:", t_in, "\n")

# ---- Call 18 (executeCode): Annual ZEV totals and 2026 model list for duty-class check ----
# annual ZEV totals for context, and check for any heavy-duty makes/models in 2026
ct |> group_by(`Data Year`) |> summarise(ZEV = sum(`Number of Vehicles`), .groups="drop") |> print(n=25)
cat("\n---- 2026 YTD models: anything plausibly heavy-duty? ----\n")
m26 <- ct26 |> distinct(MAKE, MODEL, FUEL_TYPE)
print(m26$MODEL |> sort() |> paste(collapse=", "))

# ---- Call 19 (executeCode): Check county coverage gaps in 2026 ----
all_c <- sort(unique(ct$COUNTY))
c26  <- sort(unique(ct26$COUNTY))
cat("counties ever present:", length(all_c), "| in 2026:", length(c26), "\n")
cat("missing in 2026:", paste(setdiff(all_c, c26), collapse=", "), "\n")
cat("present in 2026 but not in 2025:", paste(setdiff(c26, sort(unique(ct$COUNTY[ct$`Data Year`==2025]))), collapse=", "), "\n")
# do those counties have sales in 2025?
miss <- setdiff(all_c, c26)
ct |> filter(COUNTY %in% miss, `Data Year` >= 2024) |>
  group_by(COUNTY, `Data Year`) |> summarise(V=sum(`Number of Vehicles`), .groups="drop")
