-- =============================================================================
-- Wealdmere People Analytics: load the star schema from data/clean/*.csv (MySQL 8.0+)
--
-- Before running:
--   1. Run 01_create_schema.sql.
--   2. Enable local infile on the server and the client:
--        SET GLOBAL local_infile = 1;                       -- server (needs admin)
--        mysql --local-infile=1 -u <user> -p                -- client
--      (MySQL Workbench: Connection > Advanced > Others: OPT_LOCAL_INFILE=1)
--   3. Start the client from the portfolio/ folder so the relative paths below
--      resolve, or replace 'data/clean/' with the absolute path.
--
-- CSV conventions (written by notebooks/05_powerbi_prep.ipynb):
--   UTF-8 without BOM, comma separated, header row, ISO dates, booleans as 1/0,
--   empty field = NULL. Nullable columns are read into @variables and converted
--   with NULLIF(@x, '') so that empty strings become NULL instead of 0.
-- Load order follows the foreign keys: dimensions first, then facts.
-- =============================================================================

USE wealdmere_people;

LOAD DATA LOCAL INFILE 'data/clean/dim_date.csv'
INTO TABLE dim_date
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(date_id, date, year, quarter_label, quarter_of_year, month_number, month_name, `year_month`,
 month_end_date, is_month_end, uk_financial_year, day_of_week, is_weekday, reset_period);

LOAD DATA LOCAL INFILE 'data/clean/dim_location.csv'
INTO TABLE dim_location
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(location_id, site_code, site_name, site_type, region, store_format, planned_headcount, opened_date,
 comparison_group, is_reset_site, opened_in_window);

LOAD DATA LOCAL INFILE 'data/clean/dim_grade.csv'
INTO TABLE dim_grade
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(grade_id, grade_code, level_name, band_min_2023_24, band_max_2023_24, band_min_2024_25, band_max_2024_25,
 band_min_2025_26, band_max_2025_26, band_min_2026_27, band_max_2026_27);

LOAD DATA LOCAL INFILE 'data/clean/dim_grade_band.csv'
INTO TABLE dim_grade_band
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(grade_id, pay_year, band_min, band_max);

LOAD DATA LOCAL INFILE 'data/clean/dim_job.csv'
INTO TABLE dim_job
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(job_id, job_title, job_family, grade_id, is_manager);

LOAD DATA LOCAL INFILE 'data/clean/dim_employee.csv'
INTO TABLE dim_employee
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(employee_id, gender, age_band_at_hire, contract_type, employment_type, work_pattern, shift, hire_date,
 @termination_date, @leaver_type, @leaver_reason, recruitment_source, @manager_employee_id, location_id, job_id,
 @tenure_days_at_exit, is_leaver, is_voluntary_leaver, is_first_year_vol_leaver, in_first_year_cohort, @tenure_band_at_exit)
SET termination_date    = NULLIF(@termination_date, ''),
    leaver_type         = NULLIF(@leaver_type, ''),
    leaver_reason       = NULLIF(@leaver_reason, ''),
    manager_employee_id = NULLIF(@manager_employee_id, ''),
    tenure_days_at_exit = NULLIF(@tenure_days_at_exit, ''),
    tenure_band_at_exit = NULLIF(@tenure_band_at_exit, '');

LOAD DATA LOCAL INFILE 'data/clean/fact_headcount_monthly.csv'
INTO TABLE fact_headcount_monthly
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(snapshot_id, month_end_date, employee_id, location_id, job_id, shift, age_band, tenure_months,
 contracted_hours_per_week, fte, base_salary_fte, hourly_rate, headcount_flag, available_working_days,
 performance_rating, @manager_employee_id, @leaver_type_row, @leaver_reason_row, is_leaver_row, is_vol_leaver_row)
SET manager_employee_id = NULLIF(@manager_employee_id, ''),
    leaver_type_row     = NULLIF(@leaver_type_row, ''),
    leaver_reason_row   = NULLIF(@leaver_reason_row, '');

LOAD DATA LOCAL INFILE 'data/clean/fact_recruitment.csv'
INTO TABLE fact_recruitment
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(requisition_id, location_id, job_id, recruitment_source, opened_date, @filled_date, @days_to_fill, status,
 applications, screened, interviewed, offers, offers_accepted, @hired_employee_id,
 is_filled, is_external, is_pre_opening, offers_declined)
SET filled_date       = NULLIF(@filled_date, ''),
    days_to_fill      = NULLIF(@days_to_fill, ''),
    hired_employee_id = NULLIF(@hired_employee_id, '');

LOAD DATA LOCAL INFILE 'data/clean/fact_absence.csv'
INTO TABLE fact_absence
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(absence_id, employee_id, location_id, shift, start_date, end_date, duration_working_days, working_days_lost,
 absence_reason, is_long_term, is_open);

LOAD DATA LOCAL INFILE 'data/clean/fact_engagement_survey.csv'
INTO TABLE fact_engagement_survey
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n'
IGNORE 1 LINES
(response_id, survey_wave, wave_close_date, location_id, survey_group, tenure_band, enps_score,
 q_rota_hours, q_fair_pay, q_career, q_manager, q_wellbeing, wave_order, enps_category,
 site_wave_responses, is_reportable_site);

-- ------------------------------------------------------------ load checks
-- Expected row counts (must match docs/cleaning_log.md)
SELECT 'dim_date' AS table_name, COUNT(*) AS loaded_rows, 1004 AS expected FROM dim_date
UNION ALL SELECT 'dim_location', COUNT(*), 64 FROM dim_location
UNION ALL SELECT 'dim_grade', COUNT(*), 8 FROM dim_grade
UNION ALL SELECT 'dim_grade_band', COUNT(*), 32 FROM dim_grade_band
UNION ALL SELECT 'dim_job', COUNT(*), 57 FROM dim_job
UNION ALL SELECT 'dim_employee', COUNT(*), 5492 FROM dim_employee
UNION ALL SELECT 'fact_headcount_monthly', COUNT(*), 94223 FROM fact_headcount_monthly
UNION ALL SELECT 'fact_recruitment', COUNT(*), 2921 FROM fact_recruitment
UNION ALL SELECT 'fact_absence', COUNT(*), 7260 FROM fact_absence
UNION ALL SELECT 'fact_engagement_survey', COUNT(*), 4948 FROM fact_engagement_survey;
