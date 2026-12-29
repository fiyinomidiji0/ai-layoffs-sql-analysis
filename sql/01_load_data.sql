/* ============================================================
   Is AI Really Taking Jobs? Tech Layoffs 2020-2026
   File 01: Load raw data
   Author: Fiyin Omidiji
   Database: PostgreSQL 18

   Every raw table loads all columns as TEXT so the import can't
   fail on blanks, commas, % signs, or odd date formats. Types are
   fixed later, in the cleaning step.

   Imports were done with pgAdmin's Import/Export tool:
   Format = csv, Header = on, Delimiter = ",", Quote = "
   ============================================================ */


-- ------------------------------------------------------------
-- 1. Layoffs data (Layoffs.fyi via Kaggle, downloaded Nov 8, 2026)
-- ------------------------------------------------------------
CREATE TABLE layoffs_raw (
    company             TEXT,
    location            TEXT,
    total_laid_off      TEXT,
    date                TEXT,
    percentage_laid_off TEXT,
    industry            TEXT,
    source              TEXT,
    stage               TEXT,
    funds_raised        TEXT,
    country             TEXT,
    date_added          TEXT
);

-- Import: layoffs.csv -> layoffs_raw

-- Check: should return 4,665
SELECT COUNT(*) AS row_count
FROM layoffs_raw;

-- Check: eyeball the first rows to confirm columns lined up
SELECT *
FROM layoffs_raw
LIMIT 10;


-- ------------------------------------------------------------
-- 2. AI-attributed layoffs (Layoffs.fyi AI Layoffs tracker,
--    2024-2026, copied Dec 2, 2026)
-- ------------------------------------------------------------
CREATE TABLE ai_layoffs_raw (
    company    TEXT,
    employees  TEXT,
    percentage TEXT,
    date       TEXT
);

-- Import: ai_layoffs.csv -> ai_layoffs_raw

-- Check: should return 185
SELECT COUNT(*) AS row_count
FROM ai_layoffs_raw;


-- ------------------------------------------------------------
-- 3. Census AI use by sector (Business Trends and Outlook Survey,
--    Question 7, "Yes" answers, periods 202524 to 202622)
--    Column names get a "p" prefix because names can't start
--    with a number. Import matches by position, not name.
-- ------------------------------------------------------------
CREATE TABLE btos_ai_use_raw (
    sector  TEXT,
    p202622 TEXT, p202621 TEXT, p202620 TEXT, p202619 TEXT, p202618 TEXT,
    p202617 TEXT, p202616 TEXT, p202615 TEXT, p202614 TEXT, p202613 TEXT,
    p202612 TEXT, p202611 TEXT, p202610 TEXT, p202609 TEXT, p202608 TEXT,
    p202607 TEXT, p202606 TEXT, p202605 TEXT, p202604 TEXT, p202603 TEXT,
    p202602 TEXT, p202601 TEXT, p202526 TEXT, p202525 TEXT, p202524 TEXT
);

-- Import: btos_ai_use.csv -> btos_ai_use_raw

-- Check: should return 20 (19 sectors + XX)
SELECT COUNT(*) AS row_count
FROM btos_ai_use_raw;


-- ------------------------------------------------------------
-- 4. Industry-to-sector lookup (built by hand, 30 rows)
--    Maps each Layoffs.fyi industry to a Census NAICS sector code.
-- ------------------------------------------------------------
CREATE TABLE industry_sector_map (
    industry TEXT,
    sector   TEXT
);

-- Import: industry_sector_map.csv -> industry_sector_map

-- Check: should return 30
SELECT COUNT(*) AS row_count
FROM industry_sector_map;
