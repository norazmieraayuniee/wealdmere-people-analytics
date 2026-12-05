-- =============================================================================
-- Wealdmere People Analytics: star schema DDL (MySQL 8.0+)
-- Source: data/clean/*.csv, written by notebooks/05_powerbi_prep.ipynb
-- Run order: 01_create_schema.sql -> 02_load_data.sql -> 03_analysis_queries.sql
-- Booleans are stored as TINYINT(1) (1 = TRUE, 0 = FALSE).
-- Synthetic data, DataDNA December 2026 challenge.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS wealdmere_people;
USE wealdmere_people;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS fact_engagement_survey;
DROP TABLE IF EXISTS fact_absence;
DROP TABLE IF EXISTS fact_recruitment;
DROP TABLE IF EXISTS fact_headcount_monthly;
DROP TABLE IF EXISTS dim_employee;
DROP TABLE IF EXISTS dim_grade_band;
DROP TABLE IF EXISTS dim_job;
DROP TABLE IF EXISTS dim_grade;
DROP TABLE IF EXISTS dim_location;
DROP TABLE IF EXISTS dim_date;
SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------- dimensions
CREATE TABLE dim_date (
    date_id            INT          NOT NULL,
    date               DATE         NOT NULL,
    year               SMALLINT     NOT NULL,
    quarter_label      VARCHAR(10)  NOT NULL,
    quarter_of_year    TINYINT      NOT NULL,
    month_number       TINYINT      NOT NULL,
    month_name         VARCHAR(10)  NOT NULL,
    `year_month`       VARCHAR(7)   NOT NULL,      -- reserved word in MySQL: always backtick; text on purpose, e.g. '2025-07'
    month_end_date     DATE         NOT NULL,
    is_month_end       TINYINT(1)   NOT NULL,
    uk_financial_year  VARCHAR(7)   NOT NULL,
    day_of_week        VARCHAR(9)   NOT NULL,
    is_weekday         TINYINT(1)   NOT NULL,
    reset_period       VARCHAR(10)  NOT NULL,      -- Pre-Reset | Transition | Post-Reset
    PRIMARY KEY (date_id),
    UNIQUE KEY uq_dim_date_date (date)
) ENGINE = InnoDB;

CREATE TABLE dim_location (
    location_id        INT          NOT NULL,
    site_code          VARCHAR(8)   NOT NULL,
    site_name          VARCHAR(60)  NOT NULL,
    site_type          VARCHAR(25)  NOT NULL,
    region             VARCHAR(30)  NOT NULL,
    store_format       VARCHAR(15)  NOT NULL,
    planned_headcount  INT          NOT NULL,
    opened_date        DATE         NOT NULL,
    comparison_group   VARCHAR(25)  NOT NULL,      -- Reset (Stores) | Comparator (DC + CC) | Head Office
    is_reset_site      TINYINT(1)   NOT NULL,
    opened_in_window   TINYINT(1)   NOT NULL,
    PRIMARY KEY (location_id)
) ENGINE = InnoDB;

CREATE TABLE dim_grade (
    grade_id           INT          NOT NULL,
    grade_code         VARCHAR(3)   NOT NULL,
    level_name         VARCHAR(40)  NOT NULL,
    band_min_2023_24   INT          NOT NULL,
    band_max_2023_24   INT          NOT NULL,
    band_min_2024_25   INT          NOT NULL,
    band_max_2024_25   INT          NOT NULL,
    band_min_2025_26   INT          NOT NULL,
    band_max_2025_26   INT          NOT NULL,
    band_min_2026_27   INT          NOT NULL,
    band_max_2026_27   INT          NOT NULL,
    PRIMARY KEY (grade_id)
) ENGINE = InnoDB;

-- Long (unpivoted) version of the pay bands: one row per grade per pay year
CREATE TABLE dim_grade_band (
    grade_id           INT          NOT NULL,
    pay_year           VARCHAR(7)   NOT NULL,      -- e.g. '2025/26'
    band_min           INT          NOT NULL,
    band_max           INT          NOT NULL,
    PRIMARY KEY (grade_id, pay_year),
    CONSTRAINT fk_band_grade FOREIGN KEY (grade_id) REFERENCES dim_grade (grade_id)
) ENGINE = InnoDB;

CREATE TABLE dim_job (
    job_id             INT          NOT NULL,
    job_title          VARCHAR(60)  NOT NULL,
    job_family         VARCHAR(25)  NOT NULL,
    grade_id           INT          NOT NULL,
    is_manager         TINYINT(1)   NOT NULL,
    PRIMARY KEY (job_id),
    CONSTRAINT fk_job_grade FOREIGN KEY (grade_id) REFERENCES dim_grade (grade_id)
) ENGINE = InnoDB;

CREATE TABLE dim_employee (
    employee_id              INT          NOT NULL,
    gender                   VARCHAR(6)   NOT NULL,
    age_band_at_hire         VARCHAR(11)  NOT NULL,
    contract_type            VARCHAR(9)   NOT NULL,
    employment_type          VARCHAR(10)  NOT NULL,
    work_pattern             VARCHAR(20)  NOT NULL,
    shift                    VARCHAR(5)   NOT NULL,
    hire_date                DATE         NOT NULL,
    termination_date         DATE         NULL,
    leaver_type              VARCHAR(20)  NULL,
    leaver_reason            VARCHAR(25)  NULL,
    recruitment_source       VARCHAR(20)  NOT NULL,
    manager_employee_id      INT          NULL,      -- self-reference (hierarchy), not enforced as FK
    location_id              INT          NOT NULL,  -- latest record only (inactive path in Power BI)
    job_id                   INT          NOT NULL,  -- latest record only (inactive path in Power BI)
    tenure_days_at_exit      INT          NULL,
    is_leaver                TINYINT(1)   NOT NULL,
    is_voluntary_leaver      TINYINT(1)   NOT NULL,
    is_first_year_vol_leaver TINYINT(1)   NOT NULL,
    in_first_year_cohort     TINYINT(1)   NOT NULL,  -- hired 2024-01-01 .. 2025-09-30
    tenure_band_at_exit      VARCHAR(12)  NULL,
    PRIMARY KEY (employee_id),
    KEY ix_emp_source (recruitment_source),
    CONSTRAINT fk_emp_location FOREIGN KEY (location_id) REFERENCES dim_location (location_id),
    CONSTRAINT fk_emp_job      FOREIGN KEY (job_id)      REFERENCES dim_job (job_id)
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------- facts
CREATE TABLE fact_headcount_monthly (
    snapshot_id               INT           NOT NULL,
    month_end_date            DATE          NOT NULL,
    employee_id               INT           NOT NULL,
    location_id               INT           NOT NULL,
    job_id                    INT           NOT NULL,
    shift                     VARCHAR(5)    NOT NULL,
    age_band                  VARCHAR(11)   NOT NULL,
    tenure_months             INT           NOT NULL,
    contracted_hours_per_week DECIMAL(4,1)  NOT NULL,
    fte                       DECIMAL(4,2)  NOT NULL,
    base_salary_fte           INT           NOT NULL,
    hourly_rate               DECIMAL(7,2)  NOT NULL,
    headcount_flag            TINYINT(1)    NOT NULL,   -- employed on the last day of the month
    available_working_days    DECIMAL(5,2)  NOT NULL,
    performance_rating        VARCHAR(15)   NOT NULL,
    manager_employee_id       INT           NULL,
    leaver_type_row           VARCHAR(20)   NULL,       -- populated on the leaving row only
    leaver_reason_row         VARCHAR(25)   NULL,
    is_leaver_row             TINYINT(1)    NOT NULL,   -- month_end_date = month of termination_date
    is_vol_leaver_row         TINYINT(1)    NOT NULL,
    PRIMARY KEY (snapshot_id),
    UNIQUE KEY uq_emp_month (employee_id, month_end_date),
    KEY ix_hm_month (month_end_date),
    KEY ix_hm_location (location_id),
    CONSTRAINT fk_hm_date     FOREIGN KEY (month_end_date) REFERENCES dim_date (date),
    CONSTRAINT fk_hm_employee FOREIGN KEY (employee_id)    REFERENCES dim_employee (employee_id),
    CONSTRAINT fk_hm_location FOREIGN KEY (location_id)    REFERENCES dim_location (location_id),
    CONSTRAINT fk_hm_job      FOREIGN KEY (job_id)         REFERENCES dim_job (job_id)
) ENGINE = InnoDB;

CREATE TABLE fact_recruitment (
    requisition_id     INT          NOT NULL,
    location_id        INT          NOT NULL,
    job_id             INT          NOT NULL,
    recruitment_source VARCHAR(20)  NOT NULL,
    opened_date        DATE         NOT NULL,
    filled_date        DATE         NULL,
    days_to_fill       INT          NULL,
    status             VARCHAR(15)  NOT NULL,
    applications       INT          NOT NULL,
    screened           INT          NOT NULL,
    interviewed        INT          NOT NULL,
    offers             INT          NOT NULL,
    offers_accepted    INT          NOT NULL,
    hired_employee_id  INT          NULL,
    is_filled          TINYINT(1)   NOT NULL,   -- Filled or Offer Accepted
    is_external        TINYINT(1)   NOT NULL,   -- recruitment_source <> 'Internal'
    is_pre_opening     TINYINT(1)   NOT NULL,
    offers_declined    INT          NOT NULL,
    PRIMARY KEY (requisition_id),
    CONSTRAINT fk_rec_date     FOREIGN KEY (opened_date)       REFERENCES dim_date (date),
    CONSTRAINT fk_rec_location FOREIGN KEY (location_id)       REFERENCES dim_location (location_id),
    CONSTRAINT fk_rec_job      FOREIGN KEY (job_id)            REFERENCES dim_job (job_id),
    CONSTRAINT fk_rec_hire     FOREIGN KEY (hired_employee_id) REFERENCES dim_employee (employee_id)
) ENGINE = InnoDB;

CREATE TABLE fact_absence (
    absence_id             INT          NOT NULL,
    employee_id            INT          NOT NULL,
    location_id            INT          NOT NULL,
    shift                  VARCHAR(5)   NOT NULL,
    start_date             DATE         NOT NULL,
    end_date               DATE         NOT NULL,
    duration_working_days  INT          NOT NULL,
    working_days_lost      DECIMAL(6,2) NOT NULL,
    absence_reason         VARCHAR(20)  NOT NULL,
    is_long_term           TINYINT(1)   NOT NULL,
    is_open                TINYINT(1)   NOT NULL,
    PRIMARY KEY (absence_id),
    CONSTRAINT fk_abs_date     FOREIGN KEY (start_date)  REFERENCES dim_date (date),
    CONSTRAINT fk_abs_employee FOREIGN KEY (employee_id) REFERENCES dim_employee (employee_id),
    CONSTRAINT fk_abs_location FOREIGN KEY (location_id) REFERENCES dim_location (location_id)
) ENGINE = InnoDB;

CREATE TABLE fact_engagement_survey (
    response_id          INT          NOT NULL,
    survey_wave          VARCHAR(15)  NOT NULL,   -- text on purpose, e.g. 'October 2024'
    wave_close_date      DATE         NOT NULL,
    location_id          INT          NOT NULL,
    survey_group         VARCHAR(40)  NOT NULL,
    tenure_band          VARCHAR(20)  NOT NULL,
    enps_score           TINYINT      NOT NULL,
    q_rota_hours         TINYINT      NOT NULL,
    q_fair_pay           TINYINT      NOT NULL,
    q_career             TINYINT      NOT NULL,
    q_manager            TINYINT      NOT NULL,
    q_wellbeing          TINYINT      NOT NULL,
    wave_order           TINYINT      NOT NULL,
    enps_category        VARCHAR(10)  NOT NULL,   -- Promoter | Passive | Detractor
    site_wave_responses  INT          NOT NULL,
    is_reportable_site   TINYINT(1)   NOT NULL,   -- site-wave has >= 10 responses
    PRIMARY KEY (response_id),
    CONSTRAINT fk_srv_date     FOREIGN KEY (wave_close_date) REFERENCES dim_date (date),
    CONSTRAINT fk_srv_location FOREIGN KEY (location_id)     REFERENCES dim_location (location_id)
) ENGINE = InnoDB;
