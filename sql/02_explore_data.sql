/* ============================================================
   File 02: Explore the layoffs data before cleaning
   Author: Fiyin Omidiji

   Goal: understand the data and build the cleaning to-do list.
   Nothing in this file changes any table.
   ============================================================ */


-- Working copy for cleaning. layoffs_raw is never edited.
CREATE TABLE layoffs_staging AS
SELECT *
FROM layoffs_raw;

-- Check: should return 4,665
SELECT COUNT(*) AS row_count
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Date range
-- date is still TEXT here, so it must be converted with TO_DATE.
-- Without it, MIN/MAX sort alphabetically and return the wrong
-- range (1/1/2023 to 9/9/2024) with no error.
-- Result: 2020-03-11 to 2026-11-06
-- ------------------------------------------------------------
SELECT MIN(TO_DATE(date, 'MM/DD/YYYY')) AS earliest_date,
       MAX(TO_DATE(date, 'MM/DD/YYYY')) AS latest_date
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Size of the data
-- Result: 3,014 companies, 30 industries, 67 countries
-- ------------------------------------------------------------
SELECT COUNT(DISTINCT company)  AS company_count,
       COUNT(DISTINCT industry) AS industry_count,
       COUNT(DISTINCT country)  AS country_count
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Layoff events per industry (checking for messy labels)
-- Result: no spelling duplicates; "Other" is 5th largest
-- ------------------------------------------------------------
SELECT industry,
       COUNT(*) AS layoff_events
FROM layoffs_staging
GROUP BY industry
ORDER BY layoff_events DESC;


-- ------------------------------------------------------------
-- Missing values per column
-- COUNT(*) counts every row; COUNT(column) skips NULLs.
-- Result: total_laid_off missing in ~35% of rows,
--         percentage_laid_off in ~38%
-- ------------------------------------------------------------
SELECT COUNT(*) - COUNT(company)             AS company_nulls,
       COUNT(*) - COUNT(location)            AS location_nulls,
       COUNT(*) - COUNT(total_laid_off)      AS total_laid_off_nulls,
       COUNT(*) - COUNT(date)                AS date_nulls,
       COUNT(*) - COUNT(percentage_laid_off) AS percentage_laid_off_nulls,
       COUNT(*) - COUNT(industry)            AS industry_nulls,
       COUNT(*) - COUNT(source)              AS source_nulls,
       COUNT(*) - COUNT(stage)               AS stage_nulls,
       COUNT(*) - COUNT(funds_raised)        AS funds_raised_nulls,
       COUNT(*) - COUNT(country)             AS country_nulls,
       COUNT(*) - COUNT(date_added)          AS date_added_nulls
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Blank text that NULL checks can't see ('' or spaces only)
-- Result: 0
-- ------------------------------------------------------------
SELECT COUNT(*) AS blank_rows
FROM layoffs_staging
WHERE TRIM(company)      = ''
   OR TRIM(location)     = ''
   OR TRIM(industry)     = ''
   OR TRIM(source)       = ''
   OR TRIM(stage)        = ''
   OR TRIM(funds_raised) = ''
   OR TRIM(country)      = '';


-- ------------------------------------------------------------
-- Layoffs with no size information at all
-- Result: 759 rows. Decision: keep them (they are real layoff
-- events; SUM already skips NULL headcounts).
-- ------------------------------------------------------------
SELECT COUNT(*) AS no_size_info
FROM layoffs_staging
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;


-- ------------------------------------------------------------
-- 10 biggest layoffs (checking for typos)
-- total_laid_off is TEXT here, so it is cast to sort by amount.
-- Result: all large, well-known companies; no typos.
-- ------------------------------------------------------------
SELECT company,
       date,
       industry,
       CAST(total_laid_off AS NUMERIC) AS people_laid_off
FROM layoffs_staging
WHERE total_laid_off IS NOT NULL
ORDER BY people_laid_off DESC
LIMIT 10;


-- ------------------------------------------------------------
-- Exact duplicates (identical in every column)
-- Result: none
-- ------------------------------------------------------------
SELECT company, location, total_laid_off, date, percentage_laid_off,
       industry, source, stage, funds_raised, country, date_added,
       COUNT(*) AS copies
FROM layoffs_staging
GROUP BY company, location, total_laid_off, date, percentage_laid_off,
         industry, source, stage, funds_raised, country, date_added
HAVING COUNT(*) > 1;


-- ------------------------------------------------------------
-- Near-duplicates (same company, date, and headcount)
-- Result: 5 groups, 6 extra rows
-- ------------------------------------------------------------
SELECT company,
       date,
       total_laid_off,
       COUNT(*) AS copies
FROM layoffs_staging
GROUP BY company, date, total_laid_off
HAVING COUNT(*) > 1;

-- Full rows for those 5 companies, to see what differs
-- Result: all 5 are true duplicates (same layoff, different
-- news source or entered twice)
SELECT *
FROM layoffs_staging
WHERE company IN ('Beyond Meat', 'Cazoo', 'Terminus', 'Oda', 'FNZ')
ORDER BY company, date;
