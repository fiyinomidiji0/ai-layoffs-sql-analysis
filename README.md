# Is AI Really Taking Jobs? A SQL Analysis of Tech Layoffs (2020–2026)

![Share of tech layoffs attributed to AI by quarter](ai_share_of_layoffs.png)

## The question

Every week there's a new headline about AI replacing workers. I wanted to see what the data actually says: **how often are tech layoffs being attributed to AI, and what do those layoffs look like compared to the rest?**

## Bottom line

AI went from almost never being cited in tech layoffs to being cited in **nearly 1 in 3 of them in 2026**. These AI-attributed cuts come mostly from large companies trimming part of a big workforce, often as one of several rounds, not from companies being wiped out.

*"Attributed" means the company or press named AI as a reason. It doesn't prove AI caused the cut.*

## Key findings

**1. The share of tech layoffs attributed to AI rose from under 1% to nearly 30% in two years.**
AI was cited in 0.6% of tech layoffs in 2024, 16.2% in 2025, and 29.9% in 2026 (through Nov 6). At the peak, in April–June 2026, about half of all tech layoffs (67 of 135) were attributed to AI.

**2. AI-attributed layoffs are bigger in headcount but smaller as a share of the company.**
AI-attributed layoffs cut 1,004 people on average vs. 382 for other layoffs, but only 17.5% of the company's staff vs. 37.7%. That points to large companies trimming, not small companies shutting down.

**3. Layoffs are rising again in 2026, in fewer but larger cuts.**
Tech layoffs peaked in 2023 (1,389 layoffs, ~265,000 people) and fell to 333 in 2025. With data only through early November, 2026 has already passed all of 2025 (398 layoffs, ~142,000 people).

**4. Big tech runs on "rolling" layoffs, and the same companies lead in citing AI.**
907 companies (about 30%) cut staff more than once. Amazon averaged a layoff about every two months across 26 layoffs. Amazon, Google, Salesforce, Meta, and Oracle all appear among the AI-attributed layoffs.

**5. Sectors that use AI more tend to attribute more layoffs to it (early signal).**
The Information sector had the highest AI use in 2026 (42%, per Census data) and the highest AI-attributed layoff share (19%). With only 10 sectors, this is a pattern to watch, not a conclusion.

## Data

| Source | What it has | Rows |
|---|---|---|
| [Layoffs.fyi](https://layoffs.fyi/) via Kaggle | Tech layoff events, Mar 2020 – Nov 2026 | 4,665 raw → 4,659 clean |
| [Layoffs.fyi AI Layoffs tracker](https://layoffs.fyi/ai-layoffs/) | Layoffs where AI was cited, 2024–2026 (copied Dec 2, 2026) | 185 |
| [U.S. Census Business Trends and Outlook Survey](https://www.census.gov/hfp/btos/data_downloads) | % of businesses using AI, by sector | 20 |
| Industry → sector map (built by me) | Links Layoffs.fyi industries to Census sectors | 30 |

## Tools

- **PostgreSQL** (pgAdmin 4) for loading, cleaning, and analysis
- **Power BI** for the chart

## What I did

**1. Loaded the raw data** as all-text tables so nothing failed on import, then checked row counts against the source files.

**2. Explored before cleaning.** Checked date ranges, NULLs and blanks, distinct values, and duplicates. Found 759 layoffs with no size information (no headcount or percentage) and 6 near-duplicate rows (the same layoff entered twice).

**3. Cleaned the layoffs table**
- Removed duplicates with `ROW_NUMBER()`, keeping the most complete record
- Converted text dates and numbers to real `DATE` and `INT` types (including values like `"128.0"`)
- Fixed inconsistent location values and a one-off data entry error
- Built a final `layoffs_clean` table

**4. Validated the joins.** Matching the AI tracker to the main data on company name alone inflated counts, because the same company can have several layoffs. I joined on company, date, and headcount instead, then confirmed that 177 of 185 AI layoffs matched exactly once and that the row count didn't change after the join.

**5. Answered 6 questions** using aggregations, `CASE WHEN`, CTEs, window functions (`LAG`, `ROW_NUMBER`), and `LEFT JOIN`s.

## Repo structure

```
sql/
  01_load_data.sql                 create raw tables, import checks
  02_explore_data.sql              ranges, NULLs, duplicates
  03_clean_layoffs.sql             dedupe, type fixes, final clean table
  04_clean_supporting_tables.sql   AI tracker + Census tables
  05_validate_joins.sql            join checks before analysis
  06_analysis.sql                  questions 1–6 + chart data
data/
  layoffs.csv, ai_layoffs.csv, btos_ai_use.csv,
  industry_sector_map.csv, chart_data_quarterly.csv
ai_share_of_layoffs.png            final chart
```

## Limitations

- **Attributed isn't caused.** Some companies may cite AI for cuts that were really about cost or restructuring.
- **AI tracking starts in 2024,** so earlier years show 0% by design.
- **Headcount is missing for about a third of layoffs,** so people totals are minimums. Layoff counts are complete.
- **Data runs through Nov 6, 2026.** 8 AI-attributed layoffs fall after that date or are missing from the main data.
- **Tech companies only.** This doesn't describe the whole job market.

---

**Fiyin Omidiji**
