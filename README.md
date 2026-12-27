# A Second Opinion: Evaluating AI-Generated Data Analysis

*UC Berkeley STAT 133 — Fall 2026*

I wanted to see whether an AI coding assistant could do my data analysis correctly, and more importantly, whether I could trust how it got there. For this project, I used **Posit Assistant (Qwen3)** on two tasks I had already worked on: California zero-emission vehicle sales and cleaning California election data.

Rather than just accepting the final answers, I followed the AI's calculations back to its tool calls, tested its code on a small dataset, repeated the same prompt in a new chat, and compared its cleaning decisions with my own.

**What I found:** The two completed runs reached the correct ZEV totals, even though they used different code and made different mistakes along the way. The AI-cleaned election data also produced the same district vote totals as my own cleaned data. But I still had to check its steps and intervene when it went off track.

## The results at a glance

| What I checked | What happened |
|---|---|
| 2026 ZEV sales, using the provided workbook | Both completed runs reported **151,525** vehicles (Q1–Q2) |
| Fuel-type breakdown | **132,453** electric, **18,901** plug-in hybrid, **171** hydrogen |
| ZEV share of **all** new light-duty vehicles | **Not calculable from this workbook**: no all-vehicle denominator |
| Independent test of the agent's R pipeline | **Passed** a small dataset with known totals |
| Same prompt in a fresh Qwen3 chat | Same final counts, but different code, errors, and token usage |
| AI cleaning vs. my Project 4 cleaning | **25,245 rows** in both; same congressional vote totals for **all 52 districts** |

The underlying ZEV workbook is a **July 17, 2026 release with data through June 30, 2026**. These are historical results from that snapshot, not current vehicle-sales figures.

## What I actually tested

**1. Follow one number.** I traced the AI's **18,901 plug-in hybrid sales** back to the tool output. It came from summing 7,722 sales in Q1 and 11,179 in Q2. I also checked that the AI wasn't calculating market share from a file that only contained ZEVs.

**2. Test the code myself.** I wrapped the agent's fuel-type calculation in a function and gave it four made-up rows. I knew the answer beforehand: 11 plug-in hybrids, 5 electric vehicles, and one 2025 row that should be ignored. The `testthat::expect_equal()` check passed. The verification code is in [`checks/test_agent_totals.R`](checks/test_agent_totals.R).

**3. Ask it twice.** I started a fresh chat with the same model, prompt, and data. Both completed runs gave the same totals, but the agent took different routes to get there. One run used about 411,075 reported input tokens and the other 301,663. That is interesting, but **two runs aren't enough to measure the model's overall reliability or efficiency**.

**4. Compare cleaning choices.** For the election task, the agent initially suggested removing some zero-vote and unusual precincts. I preferred keeping them rather than assuming they were errors. We agreed on replacing suppressed entries with `NA`, converting vote columns to numbers, and removing 20 all-zero columns. The AI also added a `suppressed` flag. Neither cleaned dataset changed the district vote totals relative to the other.

## What I learned

Throughout this project, I found Posit Assistant useful for analyzing data and identifying potential issues. However, the agent often spent more time exploring the data than necessary, and I had to intervene to keep it focused on the task.

The AI was helpful with repetitive work and found some useful checks I hadn't used before, like reading the exported CSV back in to make sure the data survived correctly. **I would use an assistant again, but I think it is important to still understand my code and be in control.**

## Read the case study and code

The longer report covers the evidence, test, two-run comparison, cleaning decisions, and limitations:

- **[Read the full case study](project.qmd)** (Quarto source). After GitHub Pages is enabled, the [web version](https://beckhambeauchemin.github.io/ai-data-analysis-evaluation/) will be easier to browse.
- [`checks/test_agent_totals.R`](checks/test_agent_totals.R) — a standalone toy-data test of the AI-derived pipeline. Run with `Rscript checks/test_agent_totals.R` after installing `dplyr`, `tibble`, and `testthat`.
- [`checks/compare_cleaning.R`](checks/compare_cleaning.R) — a cleaned-up version of my original Project 4 versus AI comparison. Requires the two cleaned election CSVs and official district totals workbook supplied separately.
- [`evidence/evaluation-summary.csv`](evidence/evaluation-summary.csv) — the recorded findings in a small table.
- [`run-1/agent-code.R`](run-1/agent-code.R), [`run-2/agent-code.R`](run-2/agent-code.R), and [`run-3/agent-code.R`](run-3/agent-code.R) — excerpts of the **assistant-generated** code from the runs, not code I claim to have written or complete stand-alone programs.

The original AI conversation exports and the large raw data files are **intentionally not published**. They include local file paths and conversation records, and the source data are available separately from the data providers. For this public portfolio version, I also cleaned those files out of the Git history, not just the latest commit. The report uses the recorded results, so it can be read without those files. I kept the full original coursework and history privately.

## Sources and limitations

The ZEV task used the [California Energy Commission's New ZEV Sales data](https://www.energy.ca.gov/data-reports/energy-almanac/zero-emission-vehicle-and-infrastructure-statistics-collection/new-zev). The election task used California Statewide Database precinct returns and official 2024 district results.

This is a **small case study**, not a systematic model benchmark. I completed two comparable ZEV runs and one election-cleaning comparison. Correct answers on these tasks don't prove the assistant will behave the same way on other datasets. I also didn't establish that one cleaning approach was universally better; I checked whether its changes affected the district-level totals used in the comparison.

*Completed for STAT 133: Concepts in Computing with Data at UC Berkeley, Fall 2026. The R tests and analysis were my evaluation of work produced by an AI coding assistant.*
