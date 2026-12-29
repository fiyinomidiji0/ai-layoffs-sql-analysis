/* ============================================================
   File 06: Analysis
   Author: Fiyin Omidiji

   Tables: layoffs_clean (l), ai_layoffs_clean (a),
           industry_sector_map (i), btos_ai_use_clean
   "A layoff" = one layoff event (one row), not one person.
   People totals only include layoffs with a reported headcount.
   ============================================================ */


-- ============================================================
-- Q1: How big was the tech layoff wave each year?
-- Result: peak in 2023 (1,389 layoffs, ~265K people); 2026
-- (partial year) already exceeds all of 2025.
-- ============================================================
SELECT EXTRACT(YEAR FROM date) AS year,
       COUNT(*)                AS layoff_events,
       SUM(total_laid_off)     AS people_laid_off
FROM layoffs_clean
GROUP BY year
ORDER BY year;


-- ============================================================
-- Q2: Which industries had the most layoffs?
-- Result: Finance has the most events (552); Retail and
-- Consumer laid off the most people (fewer, bigger cuts).
-- "Other" is a catch-all, so it's shown but not compared.
-- ============================================================
SELECT industry,
       COUNT(*)            AS layoff_events,
       SUM(total_laid_off) AS people_laid_off
FROM layoffs_clean
GROUP BY industry
ORDER BY layoff_events DESC
LIMIT 10;


-- ============================================================
-- Q3 (headline): What share of layoffs was attributed to AI each year?
-- COUNT(a.company) counts only rows that matched the AI table.
-- Result: 0.6% (2024) -> 16.2% (2025) -> 29.9% (2026).
-- Note: AI tracking only starts in 2024.
-- ============================================================
SELECT EXTRACT(YEAR FROM l.date) AS year,
       COUNT(*)                  AS layoff_events,
       COUNT(a.company)          AS ai_attributed,
       ROUND(COUNT(a.company)::NUMERIC / COUNT(*) * 100, 1) AS ai_share_pct
FROM layoffs_clean AS l
LEFT JOIN ai_layoffs_clean AS a
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
GROUP BY year
ORDER BY year;


-- ============================================================
-- Q4: Do AI-attributed layoffs look different? (2024 onward)
-- Result: AI layoffs average 1,004 people vs 382, but cut a
-- smaller share of the company (17.5% vs 37.7%): big companies
-- trimming, not small companies shutting down.
-- ============================================================
SELECT CASE WHEN a.company IS NOT NULL THEN 'AI' ELSE 'Not AI' END AS layoff_type,
       COUNT(*)                                  AS layoffs,
       ROUND(AVG(l.total_laid_off), 0)           AS avg_people_laid_off,
       ROUND(AVG(l.percentage_laid_off) * 100, 1) AS avg_pct_of_staff
FROM layoffs_clean AS l
LEFT JOIN ai_layoffs_clean AS a
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
WHERE l.date >= '2024-01-01'
GROUP BY layoff_type;


-- ============================================================
-- Q5a: Which companies laid off more than once?
-- Result: 907 companies; Amazon (26), Google (19),
-- Microsoft (18), Salesforce (15) lead.
-- ============================================================
SELECT company,
       COUNT(*)            AS layoff_events,
       SUM(total_laid_off) AS people_laid_off
FROM layoffs_clean
GROUP BY company
HAVING COUNT(*) > 1
ORDER BY layoff_events DESC;


-- ============================================================
-- Q5b: Days between each company's layoffs
-- LAG fetches the previous layoff's date within each company.
-- A company's first layoff has no previous one, so it's NULL.
-- ============================================================
SELECT company,
       date,
       LAG(date) OVER (PARTITION BY company ORDER BY date)        AS previous_layoff_date,
       date - LAG(date) OVER (PARTITION BY company ORDER BY date) AS days_since_previous
FROM layoffs_clean
WHERE company IN (
    SELECT company
    FROM layoffs_clean
    GROUP BY company
    HAVING COUNT(*) > 1
)
ORDER BY company, date;


-- ============================================================
-- Q5c: Shortest average gap between layoffs (3+ layoffs)
-- Window functions can't sit inside AVG, so the gaps are built
-- in a CTE first, then averaged.
-- Result: struggling companies cut fast (Clearco, WeWork every
-- ~4 weeks); Amazon averages a layoff every ~2 months over 26.
-- ============================================================
WITH gaps AS (
    SELECT company,
           date - LAG(date) OVER (PARTITION BY company ORDER BY date) AS days_since_previous
    FROM layoffs_clean
    WHERE company IN (
        SELECT company
        FROM layoffs_clean
        GROUP BY company
        HAVING COUNT(*) >= 3
    )
)
SELECT company,
       COUNT(*)                            AS layoffs,
       ROUND(AVG(days_since_previous), 0) AS avg_days_between
FROM gaps
GROUP BY company
ORDER BY avg_days_between
LIMIT 10;


-- ============================================================
-- Q6: Do sectors with more AI use have more AI-attributed layoffs?
-- (Context, not proof: 10 sectors, small counts in some.)
-- Joins layoffs to Census sectors through industry_sector_map.
-- Result: loose pattern. Information leads on both (42% AI use,
-- 19% of layoffs attributed to AI).
-- ============================================================
WITH ai_use AS (
    SELECT sector,
           ROUND(AVG(pct_using_ai), 2) AS avg_ai_use_2026
    FROM btos_ai_use_clean
    WHERE period LIKE '2026%'
    GROUP BY sector
),
layoffs_by_sector AS (
    SELECT i.sector,
           COUNT(*)         AS layoff_events,
           COUNT(a.company) AS ai_attributed,
           ROUND(COUNT(a.company)::NUMERIC / COUNT(*) * 100, 1) AS ai_share_pct
    FROM layoffs_clean AS l
    LEFT JOIN ai_layoffs_clean AS a
      ON l.company = a.company
     AND l.date = a.date
     AND (a.employees = l.total_laid_off
          OR a.employees IS NULL
          OR l.total_laid_off IS NULL)
    LEFT JOIN industry_sector_map AS i
      ON l.industry = i.industry
    WHERE l.date >= '2024-01-01'
    GROUP BY i.sector
)
SELECT u.sector,
       u.avg_ai_use_2026,
       s.layoff_events,
       s.ai_attributed,
       s.ai_share_pct
FROM ai_use AS u
JOIN layoffs_by_sector AS s
  ON u.sector = s.sector
WHERE s.layoff_events >= 20
ORDER BY u.avg_ai_use_2026 DESC;


-- ============================================================
-- Chart data: layoffs per quarter since 2024, AI vs not
-- DATE_TRUNC rounds each date down to the start of its quarter.
-- Result: AI share peaks in 2026 Q2, when about half of tech
-- layoffs were attributed to AI. 2026 Q4 is partial (through Nov 6).
-- ============================================================
SELECT DATE_TRUNC('quarter', l.date)::DATE AS quarter,
       COUNT(a.company)                    AS ai_layoffs,
       COUNT(*) - COUNT(a.company)         AS non_ai_layoffs
FROM layoffs_clean AS l
LEFT JOIN ai_layoffs_clean AS a
  ON l.company = a.company
 AND l.date = a.date
 AND (a.employees = l.total_laid_off
      OR a.employees IS NULL
      OR l.total_laid_off IS NULL)
WHERE l.date >= '2024-01-01'
GROUP BY quarter
ORDER BY quarter;
