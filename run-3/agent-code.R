# Captured code produced by the AI assistant during the original project.
# Not a complete standalone script; retained as evidence of the model’s process.
# agent-code.R
# Clean the California 2024 general-election SR-precinct file (Statewide
# Database) for analysis of the U.S. House vote in each congressional district.
#
# Run from the project root (the directory containing data/):
#   source("agent-code.R")
#
# Cleaning decisions (audited against the raw file: 25,245 rows x 76 cols):
#   1. Drop the 20 columns that are zero on every row: registration by party
#      (DEMREG..MSCREG) and the DEMVOTE..ABSVOTE turnout shorthand. The
#      Statewide Database does not populate these at precinct level.
#   2. Keep every other column, with its original name and wide shape: the 44
#      candidate/proposition result columns, all four district codes, and
#      ELECTION / GEO_TYPE (constants, retained as provenance).
#   3. Recode the suppression token "***" to NA in those 44 columns and convert
#      them to numeric. Suppression is all-or-nothing by row (1,974 rows, each
#      with TOTVOTE 1-9), so a `suppressed` flag is added and the rows are kept.
#   4. Keep, as-is, the 5,218 zero-turnout precincts, the 4 precincts reporting
#      ballots but no House votes, and the one county-level pseudo-precinct
#      (SRPREC "99999", CDDIST 0). No rows are removed anywhere in this script.

# ---------------------------------------------------------------- data paths --
raw_path <- file.path("data", "state_g24_sov_data_by_g24_srprec.csv")
out_dir  <- file.path("data", "clean")
out_path <- file.path(out_dir, "election_clean.csv")

if (!file.exists(raw_path)) {
  stop("Could not find ", raw_path,
       "\nRun this script from the project root (the directory that has data/).")
}

# Read every column as character so SRPREC is protected: 5,614 of its values
# have leading zeros ("01", "02", ...) and 8,278 are alphanumeric ("ALHA103",
# "CP01"), so numeric coercion would destroy the identifier. It also keeps the
# result columns intact long enough to handle "***" deliberately.
raw <- read.csv(raw_path, colClasses = "character", check.names = FALSE,
                stringsAsFactors = FALSE)

stopifnot(nrow(raw) == 25245L, ncol(raw) == 76L)

# ------------------------------------------- define the column partitions ----
# Text identifiers: stay character. SRPREC / SRPREC_KEY carry leading zeros and
# alphanumeric codes and must never be coerced.
chr_id_cols <- c("SRPREC", "SRPREC_KEY", "ELECTION", "GEO_TYPE")
# Geography and frame counts: become integer.
int_cols <- c("COUNTY", "FIPS", "ADDIST", "CDDIST", "SDDIST", "BEDIST",
              "TOTREG", "TOTVOTE")
# The 44 candidate / proposition result columns, selected by office prefix.
# "PRCVOTE" (starts PRC) and "ABSVOTE" must not be swept in by this pattern.
cand_cols <- grep("^(ASS|CNG|PRS|PR_|SEN|USP|USS)", names(raw), value = TRUE)

# Whatever is left should be exactly the 20 dead columns.
other_cols <- setdiff(names(raw), c(chr_id_cols, int_cols, cand_cols))
stopifnot(
  length(cand_cols)  == 44L,
  length(other_cols) == 20L,
  !any(c("PRCVOTE", "ABSVOTE") %in% cand_cols),
  length(intersect(c(chr_id_cols, int_cols), cand_cols)) == 0L
)

# ------------------------------------------------- 1. drop all-zero columns --
# Empirical check, independent of the name patterns above: a column is dead if
# it has at least one numeric value and every numeric value is zero. Requiring
# one non-NA keeps text columns such as SRPREC from passing vacuously.
is_all_zero <- function(x) {
  v <- suppressWarnings(as.numeric(x))
  any(!is.na(v)) && all(v == 0, na.rm = TRUE)
}
zero_cols <- names(raw)[vapply(raw, is_all_zero, logical(1))]

# The two routes must agree: name-based partition == empirically all-zero.
stopifnot(setequal(zero_cols, other_cols))

clean <- raw[, setdiff(names(raw), zero_cols), drop = FALSE]

# -------------------------------- 3. *** -> NA, result columns to numeric ----
# Confirm the only non-numeric token in these columns really is the suppression
# marker, so nothing is silently turned into NA by the coercion below.
bad_tok <- unique(unlist(lapply(clean[, cand_cols], function(x) {
  x[!is.na(x) & is.na(suppressWarnings(as.numeric(x)))]
})))
stopifnot(identical(bad_tok, "***"))

# Suppression is all-or-nothing per row: every one of the 44 cells is "***" or
# none of them are. Verify before collapsing it into a single flag.
n_star <- rowSums(vapply(clean[, cand_cols], function(x) x == "***",
                         numeric(nrow(clean))))
stopifnot(all(n_star %in% c(0L, length(cand_cols))))
clean$suppressed <- n_star == length(cand_cols)

clean[cand_cols] <- lapply(clean[cand_cols], function(x) {
  as.numeric(suppressWarnings(sub("^\\*+$", NA_character_, x)))
})

# --------------------------------------------------- restore remaining types --
clean[chr_id_cols] <- lapply(clean[chr_id_cols], as.character)
clean[int_cols]    <- lapply(clean[int_cols], as.integer)

# ------------------------------------------------------- verification checks --
house_cols    <- c("CNGDEM01", "CNGDEM02", "CNGIND01", "CNGREP01", "CNGREP02")
house_votes   <- rowSums(clean[, house_cols], na.rm = TRUE)
district_rows <- !clean$suppressed & clean$CDDIST %in% 1:52

stopifnot(
  nrow(clean) == 25245L,                     # no rows dropped
  ncol(clean) == 57L,                        # 76 - 20 dead cols + 1 flag
  !any(names(clean) %in% zero_cols),
  is.character(clean$SRPREC),
  is.integer(clean$CDDIST),
  is.numeric(clean$CNGDEM01),
  sum(grepl("^0", clean$SRPREC)) == 5614L,   # leading zeros survived
  sum(clean$SRPREC == "99999") == 1L,        # pseudo-precinct retained
  sum(clean$CDDIST == 0L) == 1L,
  sum(clean$suppressed) == 1974L,
  sum(is.na(clean$CNGDEM01)) == 1974L,
  !anyNA(house_votes),                       # all-NA rows sum to 0, not NA
  all(house_votes[district_rows] <= clean$TOTVOTE[district_rows]),
  round(sum(house_votes[district_rows])) == 15103948  # reconciles statewide
)

# ------------------------------------------------------------------- write it --
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
# na = "" writes suppressed returns as empty fields, not the string "NA".
write.csv(clean, out_path, row.names = FALSE, na = "")

cat("Wrote", nrow(clean), "rows x", ncol(clean), "columns to", out_path, "\n")
cat("House votes summed over", sum(district_rows), "usable precincts:",
    format(round(sum(house_votes[district_rows])), big.mark = ","), "\n")
cat("Suppressed precincts retained with NA returns:", sum(clean$suppressed), "\n")

# -- Re-importing safely -------------------------------------------------------
# NAs were written as empty fields and SRPREC must not be coerced to numeric,
# so read the cleaned file back like this:
#
#   clean <- read.csv("data/clean/election_clean.csv",
#                     na.strings   = c("", "NA"),
#                     colClasses   = c(SRPREC     = "character",
#                                      SRPREC_KEY = "character",
#                                      ELECTION   = "character",
#                                      GEO_TYPE   = "character"),
#                     check.names  = FALSE,
#                     stringsAsFactors = FALSE)
#
# Why each argument matters:
#   colClasses  - without it "01" reads as 1 and collides with a genuinely
#                 different precinct, and the "99999" sentinel loses its
#                 meaning. Alphanumeric codes like "ALHA103" force character
#                 anyway, but only by accident of which rows are present, so
#                 declare it explicitly rather than relying on the guess.
#   na.strings  - without it, the empty House fields on the 1,974 suppressed
#                 precincts read as "" or the literal "NA" instead of missing,
#                 which breaks arithmetic or hides the gap from is.na().
#   check.names - guarantees no name mangling (e.g. PR_2_N) if the file is
#                 regenerated by a different tool.
#
# The 44 result columns are written without decimals, so read.csv type-guesses
# them as `integer` on re-import rather than the `numeric` (double) they are in
# this session. Values are identical either way and rowSums()/division behave
# the same; pass colClasses = "numeric" for those columns if you need the double
# type specifically. The `suppressed` flag also lets downstream code exclude
# those precincts directly instead of re-deriving them from missing values.
