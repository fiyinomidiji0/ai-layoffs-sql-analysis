/* ============================================================
   File 03: Clean the layoffs data
   Author: Fiyin Omidiji

   All changes happen in layoffs_staging. The final result is
   saved as layoffs_clean (4,659 rows).
   ============================================================ */


-- ------------------------------------------------------------
-- Step 1: Remove the 6 duplicate rows
-- ------------------------------------------------------------

-- Give every row a unique ID so specific rows can be deleted
ALTER TABLE layoffs_staging
ADD COLUMN id SERIAL;

-- Preview: number each copy within its duplicate group.
-- Keeper rule (row_num = 1): known stage first, then the most
-- recently added entry, then source as a tiebreaker.
-- Check: should return exactly 6 rows
WITH numbered AS (
    SELECT id,
           company,
           date,
           total_laid_off,
           stage,
           percentage_laid_off,
           source,
           date_added,
           ROW_NUMBER() OVER (
               PARTITION BY company, date, total_laid_off
               ORDER BY (stage = 'Unknown'),
                        TO_DATE(date_added, 'MM/DD/YYYY') DESC,
                        source
           ) AS row_num
    FROM layoffs_staging
)
SELECT *
FROM numbered
WHERE row_num > 1;

-- Delete every copy that isn't the keeper
WITH numbered AS (
    SELECT id,
           ROW_NUMBER() OVER (
               PARTITION BY company, date, total_laid_off
               ORDER BY (stage = 'Unknown'),
                        TO_DATE(date_added, 'MM/DD/YYYY') DESC,
                        source
           ) AS row_num
    FROM layoffs_staging
)
DELETE FROM layoffs_staging
WHERE id IN (
    SELECT id
    FROM numbered
    WHERE row_num > 1
);

-- Check: should return 4,659
SELECT COUNT(*) AS row_count
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Step 2: Manual fix for Oda (Nov 1, 2022)
-- The rule kept the copy reporting 6%, but 2 of 3 sources
-- reported 18%. Only one Oda row remains for that date.
-- ------------------------------------------------------------
UPDATE layoffs_staging
SET percentage_laid_off = '0.18'
WHERE company = 'Oda'
  AND date = '11/1/2022';


-- ------------------------------------------------------------
-- Step 3: Fix column types
-- TYPE sets the new type; USING says how to convert the
-- existing text values.
-- ------------------------------------------------------------

-- Dates: text like 11/6/2026 -> DATE
ALTER TABLE layoffs_staging
    ALTER COLUMN date       TYPE DATE USING TO_DATE(date, 'MM/DD/YYYY'),
    ALTER COLUMN date_added TYPE DATE USING TO_DATE(date_added, 'MM/DD/YYYY');

-- Numbers: text like 128.0 -> INT (via NUMERIC, since text with
-- a decimal point can't go straight to INT); 0.15 -> NUMERIC
ALTER TABLE layoffs_staging
    ALTER COLUMN total_laid_off      TYPE INT     USING total_laid_off::NUMERIC::INT,
    ALTER COLUMN percentage_laid_off TYPE NUMERIC USING percentage_laid_off::NUMERIC;

-- Check: should still return 2020-03-11 and 2026-11-06,
-- now without TO_DATE
SELECT MIN(date) AS earliest_date,
       MAX(date) AS latest_date
FROM layoffs_staging;


-- ------------------------------------------------------------
-- Step 4: Remove the ", Non-U.S." label from locations
-- 1,712 rows had it. Country is already its own column.
-- ------------------------------------------------------------

-- Preview the change side by side
SELECT location,
       REPLACE(location, ', Non-U.S.', '') AS new_location
FROM layoffs_staging
WHERE location LIKE '%, Non-U.S.';

-- Find values the REPLACE would miss
-- Result: 4 rows where location is only "Non-U.S." (no city)
SELECT company,
       location,
       country
FROM layoffs_staging
WHERE location = 'Non-U.S.';

-- City unknown, country known: set those 4 to NULL
UPDATE layoffs_staging
SET location = NULL
WHERE location = 'Non-U.S.';

-- Remove the label from the other 1,708
UPDATE layoffs_staging
SET location = REPLACE(location, ', Non-U.S.', '')
WHERE location LIKE '%, Non-U.S.';

-- Check: should return 0
SELECT COUNT(*) AS still_labeled
FROM layoffs_staging
WHERE location LIKE '%Non-U.S.%';


-- ------------------------------------------------------------
-- Step 5: Save the cleaned table
-- ------------------------------------------------------------
CREATE TABLE layoffs_clean AS
SELECT *
FROM layoffs_staging;

-- Check: should return 4,659
SELECT COUNT(*) AS row_count
FROM layoffs_clean;
