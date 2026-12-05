-- =============================================================================
-- Wealdmere People Analytics: one query per business question (MySQL 8.0+)
-- Written in portable SQL (CTEs, window functions, conditional aggregation, no
-- vendor date functions) so the same file also runs on SQLite 3.25+; it is
-- smoke-tested against SQLite in notebooks/05_powerbi_prep.ipynb.
-- Results match docs/metrics.json (the notebook checks the headline numbers).
--
-- Turnover definition used throughout (the source has no leaver flag):
--   leaving row       = monthly snapshot in the month containing termination_date
--                       (pre-computed as fact_headcount_monthly.is_vol_leaver_row)
--   annualised vol. % = 100 * 12 * SUM(is_vol_leaver_row) / SUM(headcount_flag)
-- Synthetic data, DataDNA December 2026 challenge.
-- =============================================================================

USE wealdmere_people;

-- -----------------------------------------------------------------------------
-- Q1a. Did the Store Rota and Pay Reset work? Difference-in-differences.
-- Annualised voluntary turnover Pre vs Post (Transition quarter excluded) for
-- Stores and for the comparator (DC + CC), then the difference of the changes.
-- Shows: stores fell ~17 pp, comparator ~1.5 pp, DiD ~ -16 pp.
-- Techniques: CTE chain, multi-table join, conditional aggregation.
-- -----------------------------------------------------------------------------
WITH by_period AS (
    SELECT l.comparison_group,
           d.reset_period,
           100.0 * 12 * SUM(h.is_vol_leaver_row) / SUM(h.headcount_flag) AS vol_turnover_pct
    FROM fact_headcount_monthly h
    JOIN dim_date     d ON d.date        = h.month_end_date
    JOIN dim_location l ON l.location_id = h.location_id
    WHERE d.reset_period IN ('Pre-Reset', 'Post-Reset')
    GROUP BY l.comparison_group, d.reset_period
),
pivoted AS (
    SELECT comparison_group,
           MAX(CASE WHEN reset_period = 'Pre-Reset'  THEN vol_turnover_pct END) AS pre_pct,
           MAX(CASE WHEN reset_period = 'Post-Reset' THEN vol_turnover_pct END) AS post_pct
    FROM by_period
    GROUP BY comparison_group
)
SELECT p.comparison_group,
       ROUND(p.pre_pct, 1)                AS pre_reset_pct,
       ROUND(p.post_pct, 1)               AS post_reset_pct,
       ROUND(p.post_pct - p.pre_pct, 1)   AS change_pp,
       ROUND((p.post_pct - p.pre_pct)
             - (SELECT c.post_pct - c.pre_pct FROM pivoted c
                WHERE c.comparison_group = 'Comparator (DC + CC)'), 1) AS diff_in_diff_vs_comparator_pp
FROM pivoted p
ORDER BY p.comparison_group DESC;

-- -----------------------------------------------------------------------------
-- Q1b. Did every store move the same way? Store-level change, ranked.
-- Shows: turnover fell in 49 of 59 stores; the biggest falls were in stores with
-- the highest pre-reset turnover. Milton Keynes (opened in window) excluded.
-- Techniques: CTE, join, window functions RANK() and COUNT() OVER ().
-- -----------------------------------------------------------------------------
WITH store_period AS (
    SELECT l.site_name,
           100.0 * 12 * SUM(CASE WHEN d.reset_period = 'Pre-Reset'  THEN h.is_vol_leaver_row ELSE 0 END)
                 / SUM(CASE WHEN d.reset_period = 'Pre-Reset'  THEN h.headcount_flag    ELSE 0 END) AS pre_pct,
           100.0 * 12 * SUM(CASE WHEN d.reset_period = 'Post-Reset' THEN h.is_vol_leaver_row ELSE 0 END)
                 / SUM(CASE WHEN d.reset_period = 'Post-Reset' THEN h.headcount_flag    ELSE 0 END) AS post_pct
    FROM fact_headcount_monthly h
    JOIN dim_date     d ON d.date        = h.month_end_date
    JOIN dim_location l ON l.location_id = h.location_id
    WHERE l.site_type = 'Store' AND l.opened_in_window = 0
    GROUP BY l.site_name
)
SELECT site_name,
       ROUND(pre_pct, 1)               AS pre_reset_pct,
       ROUND(post_pct, 1)              AS post_reset_pct,
       ROUND(post_pct - pre_pct, 1)    AS change_pp,
       RANK() OVER (ORDER BY post_pct - pre_pct)                          AS improvement_rank,
       SUM(CASE WHEN post_pct < pre_pct THEN 1 ELSE 0 END) OVER ()        AS stores_improved,
       COUNT(*) OVER ()                                                   AS stores_total
FROM store_period
ORDER BY change_pp;

-- -----------------------------------------------------------------------------
-- Q1c. Why did store colleagues leave, before vs after the reset?
-- Share of store voluntary leavers by reason within each period.
-- Shows: Pay and Hours & Scheduling were the top reasons pre-reset (~28%, ~25%)
-- and roughly halved; Career Progression became the #1 reason post-reset (~30%).
-- Techniques: join, window SUM() OVER (PARTITION BY) for within-period shares.
-- -----------------------------------------------------------------------------
SELECT d.reset_period,
       h.leaver_reason_row                                                  AS leaver_reason,
       COUNT(*)                                                             AS vol_leavers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY d.reset_period), 1) AS share_pct
FROM fact_headcount_monthly h
JOIN dim_date     d ON d.date        = h.month_end_date
JOIN dim_location l ON l.location_id = h.location_id
WHERE h.is_vol_leaver_row = 1
  AND l.site_type = 'Store'
  AND d.reset_period IN ('Pre-Reset', 'Post-Reset')
GROUP BY d.reset_period, h.leaver_reason_row
ORDER BY d.reset_period DESC, share_pct DESC;

-- -----------------------------------------------------------------------------
-- Q1d. Engagement: eNPS by group and survey wave, with the wave-on-wave change.
-- eNPS = % promoters (9-10) - % detractors (0-6).
-- Shows: store eNPS -11.3 -> +7.2 -> +7.9; DC + CC drifted down.
-- Techniques: CASE grouping, LAG() window function ordered by wave_order.
-- -----------------------------------------------------------------------------
WITH grp AS (
    SELECT CASE WHEN survey_group = 'Store' THEN 'Store'
                WHEN survey_group IN ('Distribution Centre', 'Contact Centre') THEN 'DC + CC'
                ELSE 'Head Office' END AS group_name,
           survey_wave, wave_order, enps_score
    FROM fact_engagement_survey
),
enps AS (
    SELECT group_name, survey_wave, wave_order, COUNT(*) AS responses,
           100.0 * SUM(CASE WHEN enps_score >= 9 THEN 1 ELSE 0 END) / COUNT(*)
         - 100.0 * SUM(CASE WHEN enps_score <= 6 THEN 1 ELSE 0 END) / COUNT(*) AS enps
    FROM grp
    GROUP BY group_name, survey_wave, wave_order
)
SELECT group_name, survey_wave, responses,
       ROUND(enps, 1)                                                                 AS enps,
       ROUND(enps - LAG(enps) OVER (PARTITION BY group_name ORDER BY wave_order), 1) AS change_vs_prev_wave
FROM enps
ORDER BY group_name, wave_order;

-- -----------------------------------------------------------------------------
-- Q2a. Where are we losing people? Length of service of voluntary leavers.
-- Shows: ~52% of voluntary leavers left within their first year.
-- Techniques: conditional aggregation, window share.
-- -----------------------------------------------------------------------------
SELECT tenure_band_at_exit,
       COUNT(*)                                              AS vol_leavers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)    AS share_pct
FROM dim_employee
WHERE is_voluntary_leaver = 1
GROUP BY tenure_band_at_exit
ORDER BY MIN(tenure_days_at_exit);

-- -----------------------------------------------------------------------------
-- Q2b. First-year resignation rate by recruitment source (fair cohort: hired
-- 2024-01-01 .. 2025-09-30, so everyone has 12 months of follow-up).
-- Shows: Employee Referral ~21% vs Job Board ~54% (about 33 pp apart).
-- Techniques: aggregation + window MIN/MAX to show the spread on every row.
-- -----------------------------------------------------------------------------
WITH src AS (
    SELECT recruitment_source,
           COUNT(*)                                          AS hires,
           SUM(is_first_year_vol_leaver)                     AS first_year_resignations,
           100.0 * SUM(is_first_year_vol_leaver) / COUNT(*)  AS fy_resign_pct
    FROM dim_employee
    WHERE in_first_year_cohort = 1
    GROUP BY recruitment_source
)
SELECT recruitment_source, hires, first_year_resignations,
       ROUND(fy_resign_pct, 1)                                                AS fy_resign_pct,
       ROUND(MAX(fy_resign_pct) OVER () - MIN(fy_resign_pct) OVER (), 1)      AS spread_best_to_worst_pp
FROM src
ORDER BY fy_resign_pct;

-- -----------------------------------------------------------------------------
-- Q2c. Voluntary turnover by age band (age on the monthly row, so leavers and
-- their headcount sit in the same band).
-- Shows: 18-24 highest at ~54% vs ~29% company-wide.
-- -----------------------------------------------------------------------------
SELECT h.age_band,
       SUM(h.is_vol_leaver_row)                                             AS vol_leavers,
       ROUND(1.0 * SUM(h.headcount_flag) / COUNT(DISTINCT h.month_end_date), 0) AS avg_headcount,
       ROUND(100.0 * 12 * SUM(h.is_vol_leaver_row) / SUM(h.headcount_flag), 1)  AS vol_turnover_pct
FROM fact_headcount_monthly h
GROUP BY h.age_band
ORDER BY h.age_band;

-- -----------------------------------------------------------------------------
-- Q3a. Which job families take longest to fill? MEDIAN days to fill.
-- MySQL has no MEDIAN(): rank rows within each family and average the middle one
-- (odd count) or two (even count). Filled + Offer Accepted requisitions only.
-- Shows: Store Operations fastest (~19 days), Technology slowest (~62 days).
-- Techniques: CTE, join, ROW_NUMBER() and COUNT() OVER (PARTITION BY).
-- -----------------------------------------------------------------------------
WITH ranked AS (
    SELECT j.job_family,
           r.days_to_fill,
           ROW_NUMBER() OVER (PARTITION BY j.job_family ORDER BY r.days_to_fill) AS rn,
           COUNT(*)     OVER (PARTITION BY j.job_family)                         AS n
    FROM fact_recruitment r
    JOIN dim_job j ON j.job_id = r.job_id
    WHERE r.is_filled = 1
)
SELECT job_family,
       MAX(n)                       AS filled_requisitions,
       ROUND(AVG(days_to_fill), 1)  AS median_days_to_fill
FROM ranked
WHERE rn * 2 BETWEEN n AND n + 2          -- the middle row(s)
GROUP BY job_family
ORDER BY median_days_to_fill;

-- -----------------------------------------------------------------------------
-- Q3b. Which external channel converts offers best? Channel scorecard:
-- offer acceptance, median time to fill and first-year resignation together.
-- Shows: Employee Referral leads on acceptance (~92%) and first-year retention.
-- Techniques: three CTEs joined, median via window functions, multi-table join.
-- -----------------------------------------------------------------------------
WITH acceptance AS (
    SELECT recruitment_source,
           SUM(offers)          AS offers,
           SUM(offers_accepted) AS accepted,
           100.0 * SUM(offers_accepted) / SUM(offers) AS acceptance_pct
    FROM fact_recruitment
    WHERE is_external = 1
    GROUP BY recruitment_source
),
ttf AS (
    SELECT recruitment_source, AVG(days_to_fill) AS median_days_to_fill
    FROM (SELECT recruitment_source, days_to_fill,
                 ROW_NUMBER() OVER (PARTITION BY recruitment_source ORDER BY days_to_fill) AS rn,
                 COUNT(*)     OVER (PARTITION BY recruitment_source)                       AS n
          FROM fact_recruitment
          WHERE is_external = 1 AND is_filled = 1) x
    WHERE rn * 2 BETWEEN n AND n + 2
    GROUP BY recruitment_source
),
retention AS (
    SELECT recruitment_source, 100.0 * SUM(is_first_year_vol_leaver) / COUNT(*) AS fy_resign_pct
    FROM dim_employee
    WHERE in_first_year_cohort = 1
    GROUP BY recruitment_source
)
SELECT a.recruitment_source,
       a.offers, a.accepted,
       ROUND(a.acceptance_pct, 1)       AS acceptance_pct,
       t.median_days_to_fill,
       ROUND(r.fy_resign_pct, 1)        AS first_year_resign_pct
FROM acceptance a
JOIN ttf       t ON t.recruitment_source = a.recruitment_source
JOIN retention r ON r.recruitment_source = a.recruitment_source
ORDER BY a.acceptance_pct DESC;

-- -----------------------------------------------------------------------------
-- Q4. Sickness absence rate by site type x shift, and by quarter of year.
-- Rate = SUM(working_days_lost) / SUM(available_working_days). Each table is
-- filtered by its own shift column (the two shift columns are not related).
-- Shows: DC night shift highest (~5.8% vs ~2.7% company); Q1 the worst quarter.
-- Techniques: two aggregated CTEs joined on a composite key; UNION ALL for a
-- company total row; CROSS JOIN for a vs-company comparison.
-- -----------------------------------------------------------------------------
WITH lost AS (
    SELECT l.site_type, a.shift, SUM(a.working_days_lost) AS days_lost
    FROM fact_absence a
    JOIN dim_location l ON l.location_id = a.location_id
    GROUP BY l.site_type, a.shift
),
avail AS (
    SELECT l.site_type, h.shift, SUM(h.available_working_days) AS days_available
    FROM fact_headcount_monthly h
    JOIN dim_location l ON l.location_id = h.location_id
    GROUP BY l.site_type, h.shift
),
company AS (
    SELECT (SELECT SUM(working_days_lost) FROM fact_absence)
         / (SELECT SUM(available_working_days) FROM fact_headcount_monthly) AS rate
)
SELECT v.site_type, v.shift,
       ROUND(100.0 * lo.days_lost / v.days_available, 2)                AS absence_rate_pct,
       ROUND(100.0 * (lo.days_lost / v.days_available - c.rate), 2)     AS vs_company_pp
FROM avail v
JOIN lost  lo ON lo.site_type = v.site_type AND lo.shift = v.shift
CROSS JOIN company c
UNION ALL
SELECT 'Company', 'All', ROUND(100.0 * rate, 2), 0 FROM company
ORDER BY absence_rate_pct DESC;

-- Q4 (continued): by quarter of year, comparing the same quarter across years.
WITH lost AS (
    SELECT d.quarter_of_year, SUM(a.working_days_lost) AS days_lost
    FROM fact_absence a JOIN dim_date d ON d.date = a.start_date
    GROUP BY d.quarter_of_year
),
avail AS (
    SELECT d.quarter_of_year, SUM(h.available_working_days) AS days_available
    FROM fact_headcount_monthly h JOIN dim_date d ON d.date = h.month_end_date
    GROUP BY d.quarter_of_year
)
SELECT v.quarter_of_year,
       ROUND(100.0 * lo.days_lost / v.days_available, 2) AS absence_rate_pct
FROM avail v JOIN lost lo ON lo.quarter_of_year = v.quarter_of_year
ORDER BY absence_rate_pct DESC;

-- -----------------------------------------------------------------------------
-- Q5. Gender pay gap: fairness or structure? Snapshot 2026-04-30, base hourly pay.
-- Median gap overall and within each grade, plus the share of women per grade.
-- Shows: ~6.3% gap overall, ~0% within grades G1-G3; women concentrated in G1.
-- Techniques: CTE, 4-table join, median via ROW_NUMBER, conditional pivot,
-- GROUPING into an 'All grades' row with UNION ALL.
-- -----------------------------------------------------------------------------
WITH snap AS (
    SELECT g.grade_code, e.gender, h.hourly_rate
    FROM fact_headcount_monthly h
    JOIN dim_employee e ON e.employee_id = h.employee_id
    JOIN dim_job      j ON j.job_id      = h.job_id
    JOIN dim_grade    g ON g.grade_id    = j.grade_id
    WHERE h.month_end_date = '2026-04-30' AND h.headcount_flag = 1
),
by_grade AS (
    SELECT grade_code, gender, hourly_rate,
           ROW_NUMBER() OVER (PARTITION BY grade_code, gender ORDER BY hourly_rate) AS rn,
           COUNT(*)     OVER (PARTITION BY grade_code, gender)                      AS n
    FROM snap
    UNION ALL
    SELECT 'All grades', gender, hourly_rate,
           ROW_NUMBER() OVER (PARTITION BY gender ORDER BY hourly_rate),
           COUNT(*)     OVER (PARTITION BY gender)
    FROM snap
),
medians AS (
    SELECT grade_code, gender, MAX(n) AS headcount, AVG(hourly_rate) AS median_hourly
    FROM by_grade
    WHERE rn * 2 BETWEEN n AND n + 2
    GROUP BY grade_code, gender
)
SELECT grade_code,
       SUM(headcount)                                                         AS headcount,
       ROUND(100.0 * SUM(CASE WHEN gender = 'Female' THEN headcount ELSE 0 END) / SUM(headcount), 1) AS pct_female,
       ROUND(MAX(CASE WHEN gender = 'Male'   THEN median_hourly END), 2)      AS median_male,
       ROUND(MAX(CASE WHEN gender = 'Female' THEN median_hourly END), 2)      AS median_female,
       ROUND(100.0 * (MAX(CASE WHEN gender = 'Male' THEN median_hourly END)
                    - MAX(CASE WHEN gender = 'Female' THEN median_hourly END))
                   / MAX(CASE WHEN gender = 'Male' THEN median_hourly END), 1) AS median_gap_pct
FROM medians
GROUP BY grade_code
ORDER BY CASE WHEN grade_code = 'All grades' THEN 0 ELSE 1 END, grade_code;

-- -----------------------------------------------------------------------------
-- Q6. Monitoring view for the 2027 plan: monthly voluntary turnover with a
-- 3-month rolling annualised rate, Stores vs comparator.
-- Shows the shape of the change: stores ~40%+ before the reset, ~22-27% after.
-- Techniques: window frame ROWS BETWEEN 2 PRECEDING AND CURRENT ROW.
-- -----------------------------------------------------------------------------
WITH monthly AS (
    SELECT l.comparison_group, h.month_end_date,
           SUM(h.is_vol_leaver_row) AS vol_leavers,
           SUM(h.headcount_flag)    AS headcount
    FROM fact_headcount_monthly h
    JOIN dim_location l ON l.location_id = h.location_id
    WHERE l.comparison_group <> 'Head Office'
    GROUP BY l.comparison_group, h.month_end_date
)
SELECT comparison_group, month_end_date, vol_leavers, headcount,
       ROUND(100.0 * 12 * SUM(vol_leavers) OVER w / SUM(headcount) OVER w, 1) AS rolling_3m_vol_turnover_pct
FROM monthly
WINDOW w AS (PARTITION BY comparison_group ORDER BY month_end_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
ORDER BY comparison_group, month_end_date;
