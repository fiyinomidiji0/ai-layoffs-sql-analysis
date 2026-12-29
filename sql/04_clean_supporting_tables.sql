/* ============================================================
   File 04: Clean the AI layoffs and Census tables
   Author: Fiyin Omidiji

   Cleaning pattern (read inside out):
     NULLIF turns a placeholder (an em dash or S) into NULL,
     REPLACE strips commas or % signs,
     then the cast converts the clean text to a number.
   Cast last: casting '21,000' or '45.0%' directly fails.
   ============================================================ */


-- ------------------------------------------------------------
-- 1. ai_layoffs_clean
--    employees: '21,000' -> 21000, em dash -> NULL
--    percentage: '13%' -> 0.13 (decimal, matching layoffs_clean)
-- ------------------------------------------------------------

-- Preview original and cleaned values side by side
SELECT company,
       employees,
       REPLACE(NULLIF(employees, '—'), ',', '')::INT AS employees_clean,
       percentage,
       ROUND(REPLACE(NULLIF(percentage, '—'), '%', '')::NUMERIC / 100, 2) AS percentage_clean,
       date::DATE AS date
FROM ai_layoffs_raw;

CREATE TABLE ai_layoffs_clean AS
SELECT company,
       REPLACE(NULLIF(employees, '—'), ',', '')::INT AS employees,
       ROUND(REPLACE(NULLIF(percentage, '—'), '%', '')::NUMERIC / 100, 2) AS percentage,
       date::DATE AS date
FROM ai_layoffs_raw;

-- Check: should return 185
SELECT COUNT(*) AS row_count
FROM ai_layoffs_clean;


-- ------------------------------------------------------------
-- 2. btos_ai_use_clean
--    Reshape from wide (one column per period) to long (one row
--    per sector per period), then clean the percentage.
--    CROSS JOIN LATERAL builds a small (period, value) table for
--    each sector from that sector's own columns.
--    'S' = suppressed by the Census -> NULL. '45.0%' -> 0.45
-- ------------------------------------------------------------
CREATE TABLE btos_ai_use_clean AS
SELECT r.sector,
       v.period,
       ROUND(REPLACE(NULLIF(v.pct_using_ai, 'S'), '%', '')::NUMERIC / 100, 2) AS pct_using_ai
FROM btos_ai_use_raw AS r
CROSS JOIN LATERAL (
    VALUES ('202622', r.p202622), ('202621', r.p202621), ('202620', r.p202620),
           ('202619', r.p202619), ('202618', r.p202618), ('202617', r.p202617),
           ('202616', r.p202616), ('202615', r.p202615), ('202614', r.p202614),
           ('202613', r.p202613), ('202612', r.p202612), ('202611', r.p202611),
           ('202610', r.p202610), ('202609', r.p202609), ('202608', r.p202608),
           ('202607', r.p202607), ('202606', r.p202606), ('202605', r.p202605),
           ('202604', r.p202604), ('202603', r.p202603), ('202602', r.p202602),
           ('202601', r.p202601), ('202526', r.p202526), ('202525', r.p202525),
           ('202524', r.p202524)
) AS v(period, pct_using_ai);

-- Check: should return 500 (20 sectors x 25 periods)
SELECT COUNT(*) AS row_count
FROM btos_ai_use_clean;

-- Spot check: sector 51, period 202620 should be 0.50
SELECT *
FROM btos_ai_use_clean
WHERE sector = '51'
  AND period = '202620';
