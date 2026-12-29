# Is AI Really Taking Jobs? A SQL Analysis of Tech Layoffs (2020–2026)

![Share of tech layoffs attributed to AI by quarter](ai_share_of_layoffs.png)

## The question

Every week there's a new headline about AI replacing workers. I wanted to see what the data actually says: **how often are tech layoffs being attributed to AI, and what do those layoffs look like compared to the rest?**

## Bottom line

AI has quickly become one of the most common reasons given for tech layoffs. **About 1 in 3 tech layoffs in 2026 were linked to AI, up from almost none in 2024.** So far, it's mostly large companies trimming staff, not companies going under.

## Three things to know

**1. AI is now a mainstream reason for cutting jobs.**
Fewer than 1 in 100 tech layoffs were linked to AI in 2024. By 2026, it was about 1 in 3. At the peak, from April to June 2026, it was half (67 of 135 layoffs).

**2. It's big companies trimming, not small ones collapsing.**
AI-linked layoffs let go of about 1,000 people on average, nearly 3 times more than other layoffs. But they cut only about 1 in 6 of a company's employees, compared with more than 1 in 3 for other layoffs. The same giants cut again and again: Amazon has had 26 rounds of layoffs, about one every two months, and Amazon, Google, Salesforce, Meta, and Oracle all appear on the AI list.

**3. Layoffs are rising again.**
Tech layoffs peaked in 2023 (about 265,000 people) and then fell sharply. But 2026 has already had more layoffs than all of 2025, with data only through early November.

## What this means

- **Expect AI to keep showing up as a reason for job cuts,** especially at tech and media companies. They use AI the most (42% of them, per the U.S. Census) and link the most layoffs to it (about 1 in 5).
- **For employees, the bigger risk is repeated trimming at large companies,** not those companies disappearing.
- **The key thing to watch in 2027:** AI-linked layoffs dropped from half of all layoffs in April–June 2026 to about 1 in 6 in July–September. Whether that's a pause or the start of a slowdown isn't clear yet.

*"Linked to AI" means the company or news reports named AI as a reason. That doesn't prove AI actually replaced those jobs.*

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

**Fiyin Omidiji** · [LinkedIn](https://www.linkedin.com/in/fiyin-omidiji/)
