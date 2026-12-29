/* ============================================================
   File 05: Validate the join between layoffs and AI layoffs
   Author: Fiyin Omidiji

   One row in each table = one layoff event, so the join has to
   identify a single layoff. Company alone isn't enough (Amazon
   has 26 layoffs). Company + date almost works, but Salesforce
   had two AI-attributed layoffs on 2025-09-03 (93 and 30 people)
   that cross-matched. Adding headcount fixes it, with NULL
   handling so layoffs without a reported number still match:

     ON l.company = a.company
    AND l.date = a.date
    AND (a.employees = l.total_laid_off
         OR a.employees IS NULL
         OR l.total_laid_off IS NULL)
   ============================================================ */


-- ------------------------------------------------------------
-- Check 1: how many AI layoffs match?
-- Result: 177 of 185
-- ------------------------------------------------------------
SELECT COUNT(*) AS matched_ai_layoffs
FROM ai_layoffs_clean AS a
JOIN layoffs_clean AS l
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL);


-- ------------------------------------------------------------
-- Check 2: no AI layoff matches more than one row
-- Result: 0 rows
-- ------------------------------------------------------------
SELECT a.company,
       a.date,
       a.employees,
       COUNT(*) AS matches
FROM ai_layoffs_clean AS a
JOIN layoffs_clean AS l
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
GROUP BY a.company, a.date, a.employees
HAVING COUNT(*) > 1;


-- ------------------------------------------------------------
-- Check 3: which AI layoffs don't match, and why?
-- Result: 8 rows. 6 are dated after Nov 6, 2026 (the last date
-- in the Kaggle snapshot). ServiceNow (2026-11-06) and Basis
-- Technologies (2026-10-20) are missing from the main data.
-- ------------------------------------------------------------
SELECT a.*
FROM ai_layoffs_clean AS a
LEFT JOIN layoffs_clean AS l
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
WHERE l.company IS NULL
ORDER BY a.date DESC;

-- Confirm the two in-range misses aren't name or date mismatches
SELECT *
FROM layoffs_clean
WHERE company IN ('ServiceNow', 'Basis Technologies')
ORDER BY company, date;


-- ------------------------------------------------------------
-- Check 4: a LEFT JOIN must not change the left table's count
-- Both should return 1,365 (layoffs since 2024)
-- ------------------------------------------------------------
SELECT COUNT(*) AS before_join
FROM layoffs_clean
WHERE date >= '2024-01-01';

SELECT COUNT(*) AS after_join
FROM layoffs_clean AS l
LEFT JOIN ai_layoffs_clean AS a
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
LEFT JOIN industry_sector_map AS i
  ON l.industry = i.industry
WHERE l.date >= '2024-01-01';
