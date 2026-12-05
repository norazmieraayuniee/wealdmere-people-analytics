# Data dictionary: cleaned star schema (`data/clean/`)

Generated from the final CSVs written by `notebooks/05_powerbi_prep.ipynb`. Types, examples and ranges are read from the data itself. **Derived** marks columns added in this project (see `cleaning_log.md`). Booleans are stored as 1/0 (TRUE/FALSE after Power Query). Source column = the column in the original challenge file. Synthetic data, DataDNA December 2026 challenge.

## `dim_date`  (1,004 rows × 14 columns)

One row per calendar day, 2024-01-01 to 2026-09-30. Relates to every fact date column.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `date_id` | integer | Surrogate key, 1 = 2024-01-01 | 503 | key | date_id |
| `date` | date | Calendar date (join key for all fact dates) | 2025-05-17 | 2024-01-01 – 2026-09-30 | date |
| `year` | integer | Calendar year | 2025 | 2024 – 2026 | year |
| `quarter_label` | text | Calendar quarter label | 2025 Q2 | 2024 Q1, 2024 Q2, 2024 Q3, 2024 Q4, 2025 Q1, 2025 Q2, 2025 Q3, 2025 Q4, 2026 Q1, 2026 Q2, 2026 Q3 | quarter_label |
| `quarter_of_year` | integer | Quarter number 1–4, for comparing the same quarter across years | 2 | 1 – 4 | quarter_of_year |
| `month_number` | integer | Month number | 5 | 1 – 12 | month_number |
| `month_name` | text | Month name | May | April, August, December, February, January, July, June, March, May, November, October, September | month_name |
| `year_month` | text | Year-month label; **text**, never a date (MySQL: backtick, reserved word) | 2025-05 | 33 distinct values | year_month |
| `month_end_date` | date | Last day of the month | 2025-05-31 | 2024-01-31 – 2026-09-30 | month_end_date |
| `is_month_end` | boolean (1/0) | 1 on snapshot dates | 0 | 0, 1 | is_month_end |
| `uk_financial_year` | text | UK financial / Wealdmere pay year (Apr–Mar) | 2025/26 | 2023/24, 2024/25, 2025/26, 2026/27 | uk_financial_year |
| `day_of_week` | text | Day name | Saturday | Friday, Monday, Saturday, Sunday, Thursday, Tuesday, Wednesday | day_of_week |
| `is_weekday` | boolean (1/0) | 1 Mon–Fri (working days; bank holidays not removed) | 0 | 0, 1 | is_weekday |
| `reset_period` | text | Pre-Reset (to 31 Mar 2025), Transition (Apr–Jun 2025), Post-Reset (from 1 Jul 2025) | Transition | Post-Reset, Pre-Reset, Transition | reset_period |

## `dim_location`  (64 rows × 11 columns)

One row per site (60 stores, 2 distribution centres, 1 contact centre, 1 head office).

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `location_id` | integer | Surrogate key | 33 | key | location_id |
| `site_code` | text | Site code | ST029 | 64 distinct values | site_code |
| `site_name` | text | Site name (stores named after town) | Wolverhampton | 64 distinct values | site_name |
| `site_type` | text | Store, Distribution Centre, Contact Centre or Head Office | Store | Contact Centre, Distribution Centre, Head Office, Store | site_type |
| `region` | text | UK ITL1 region | West Midlands | East Midlands, East of England, London, North East, North West, Northern Ireland, Scotland, South East, South West, Wales, West Midlands, Yorkshire and The Humber | region |
| `store_format` | text | Large Format / Standard / Compact; Not Applicable for non-stores | Standard | Compact, Large Format, Not Applicable, Standard | store_format |
| `planned_headcount` | integer | Planned positions (filled + vacant) | 30 | 19 – 280 | planned_headcount |
| `opened_date` | date | Site opening date | 2007-07-21 | 1994-03-07 – 2024-10-05 | opened_date |
| `comparison_group` | text | **Derived.** Reset (Stores) / Comparator (DC + CC) / Head Office: the difference-in-differences groups | Reset (Stores) | Comparator (DC + CC), Head Office, Reset (Stores) | site_type |
| `is_reset_site` | boolean (1/0) | **Derived.** 1 for stores (received the reset) | 1 | 0, 1 | site_type |
| `opened_in_window` | integer | **Derived.** 1 if the site opened after 2024-01-01 (no full pre-period) | 0 | 0 – 1 | opened_date |

## `dim_grade`  (8 rows × 11 columns)

One row per grade, G1 (entry) to G8 (Chief Executive), with pay bands per pay year (wide).

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `grade_id` | integer | Surrogate key | 5 | key | grade_id |
| `grade_code` | text | G1–G8 | G5 | G1, G2, G3, G4, G5, G6, G7, G8 | grade_code |
| `level_name` | text | Grade level name | Manager and Senior Professional | Chief Executive, Director, Manager and Senior Professional, Operative and Advisor, Professional and Deputy Manager, Senior Manager, Store Colleague, Team Leader and Specialist | level_name |
| `band_min_2023_24` | integer | Pay band minimum, full-time annual base salary (GBP), pay year 2023/24 | 36500 | 20,475 – 211,500 | band_min_2023_24 |
| `band_max_2023_24` | integer | Pay band maximum, full-time annual base salary (GBP), pay year 2023/24 | 48100 | 21,499 – 307,700 | band_max_2023_24 |
| `band_min_2024_25` | integer | Pay band minimum, full-time annual base salary (GBP), pay year 2024/25 | 38000 | 22,425 – 220,000 | band_min_2024_25 |
| `band_max_2024_25` | integer | Pay band maximum, full-time annual base salary (GBP), pay year 2024/25 | 50000 | 23,546 – 320,000 | band_max_2024_25 |
| `band_min_2025_26` | integer | Pay band minimum, full-time annual base salary (GBP), pay year 2025/26 | 39700 | 24,570 – 229,900 | band_min_2025_26 |
| `band_max_2025_26` | integer | Pay band maximum, full-time annual base salary (GBP), pay year 2025/26 | 52300 | 25,799 – 334,400 | band_max_2025_26 |
| `band_min_2026_27` | integer | Pay band minimum, full-time annual base salary (GBP), pay year 2026/27 | 41100 | 25,545 – 237,900 | band_min_2026_27 |
| `band_max_2026_27` | integer | Pay band maximum, full-time annual base salary (GBP), pay year 2026/27 | 54100 | 26,822 – 346,100 | band_max_2026_27 |

## `dim_grade_band`  (32 rows × 4 columns)

**Derived** (unpivot of dim_grade): one row per grade per pay year.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `grade_id` | integer | Grade key | 5 | key | dim_grade.grade_id |
| `pay_year` | text | Pay year label, e.g. 2025/26 | 2023/24 | 2023/24, 2024/25, 2025/26, 2026/27 | dim_grade.band_* column name |
| `band_min` | integer | Band minimum, GBP per year full-time | 36500 | 20,475 – 237,900 | dim_grade.band_min_* |
| `band_max` | integer | Band maximum, GBP per year full-time | 48100 | 21,499 – 346,100 | dim_grade.band_max_* |

## `dim_job`  (57 rows × 5 columns)

One row per job.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `job_id` | integer | Surrogate key | 29 | key | job_id |
| `job_title` | text | Job title | Merchandise Analyst | 57 distinct values | job_title |
| `job_family` | text | Job family | Commercial | Commercial, Customer Service, Logistics, Store Operations, Support Functions, Technology | job_family |
| `grade_id` | integer | Grade of the job | 4 | key | grade_id |
| `is_manager` | boolean (1/0) | 1 if the job manages colleagues | 0 | 0, 1 | is_manager |

## `dim_employee`  (5,492 rows × 21 columns)

One row per colleague employed at any time in the window. Site/job/shift are the **latest** record only.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `employee_id` | integer | Surrogate key | 2747 | key | employee_id |
| `gender` | text | Sex as recorded for gender pay gap reporting | Female | Female, Male | gender |
| `age_band_at_hire` | text | Age band on hire date (monthly age band is on the fact) | 45-54 | 18-24, 25-34, 35-44, 45-54, 55 and over | age_band_at_hire |
| `contract_type` | text | Full Time (37.5 h) or Part Time | Full Time | Full Time, Part Time | contract_type |
| `employment_type` | text | Permanent or Fixed Term | Permanent | Fixed Term, Permanent | employment_type |
| `work_pattern` | text | Working pattern at latest site | Store Rota | Contact Centre Rota, Office Hybrid, Store Rota, Warehouse Shifts | work_pattern |
| `shift` | text | Day/Night at latest record | Day | Day, Night | shift |
| `hire_date` | date | First day of employment (may pre-date 2024) | 2023-01-30 | 2000-10-10 – 2026-09-30 | hire_date |
| `termination_date` | date | Last day of employment; NULL if still employed on 2026-09-30 | 2024-01-25 | 2024-01-01 – 2026-09-29 · 2,801 NULL | termination_date |
| `leaver_type` | text | Voluntary, Involuntary, Retirement, End of Fixed Term; NULL if employed | Voluntary | End of Fixed Term, Involuntary, Retirement, Voluntary · 2,801 NULL | leaver_type |
| `leaver_reason` | text | Main reason at exit; NULL if employed | Pay | 15 distinct values · 2,801 NULL | leaver_reason |
| `recruitment_source` | text | Channel the colleague was first hired through | Social Media | Careers Website, Employee Referral, Job Board, Recruitment Agency, Social Media | recruitment_source |
| `manager_employee_id` | integer | Line manager's employee_id (self-reference); NULL only for the CEO | 2721 | key · 1 NULL | manager_employee_id |
| `location_id` | integer | Site at latest record (inactive relationship) | 64 | key | location_id |
| `job_id` | integer | Job at latest record (inactive relationship) | 1 | key | job_id |
| `tenure_days_at_exit` | integer | **Derived.** termination_date − hire_date in days; NULL if employed | 12 | 1 – 8397 · 2,801 NULL | hire_date, termination_date |
| `is_leaver` | boolean (1/0) | **Derived.** 1 if termination_date is not NULL | 1 | 0, 1 | termination_date |
| `is_voluntary_leaver` | boolean (1/0) | **Derived.** 1 if leaver_type = Voluntary | 1 | 0, 1 | leaver_type |
| `is_first_year_vol_leaver` | boolean (1/0) | **Derived.** 1 if voluntary and tenure_days_at_exit < 365 | 0 | 0, 1 | leaver_type, hire_date, termination_date |
| `in_first_year_cohort` | integer | **Derived.** 1 if hired 2024-01-01 to 2025-09-30 (full 12-month follow-up) | 0 | 0 – 1 | hire_date |
| `tenure_band_at_exit` | text | **Derived.** 0-3 months … 5+ years; NULL if employed | 0-3 months | 0-3 months, 1-2 years, 2-5 years, 3-6 months, 5+ years, 6-12 months · 2,801 NULL | tenure_days_at_exit |

## `fact_headcount_monthly`  (94,223 rows × 20 columns)

**Primary table.** One row per colleague per month employed on at least one day (monthly snapshot).

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `snapshot_id` | integer | Surrogate key | 47112 | key | snapshot_id |
| `month_end_date` | date | Snapshot month (last day) | 2025-05-31 | 2024-01-31 – 2026-09-30 | month_end_date |
| `employee_id` | integer | Colleague | 2282 | key | employee_id |
| `location_id` | integer | Site at month end (or last day employed) | 47 | key | location_id |
| `job_id` | integer | Job at month end | 1 | key | job_id |
| `shift` | text | Day/Night at month end | Day | Day, Night | shift |
| `age_band` | text | Age band at month end | 55 and over | 18-24, 25-34, 35-44, 45-54, 55 and over | age_band |
| `tenure_months` | integer | Completed months of service | 28 | 0 – 311 | tenure_months |
| `contracted_hours_per_week` | decimal | Contracted weekly hours | 37.5 | 8 – 37.50 | contracted_hours_per_week |
| `fte` | decimal | Hours ÷ 37.5 | 1.0 | 0.21 – 1 | fte |
| `base_salary_fte` | integer | Full-time annual base salary (GBP), no premiums/bonus | 24836 | 20,476 – 249,152 | base_salary_fte |
| `hourly_rate` | decimal | Base hourly pay (GBP) = base_salary_fte ÷ 1,950 | 12.74 | 10.50 – 127.77 | hourly_rate |
| `headcount_flag` | boolean (1/0) | 1 if employed on the last day of the month; **use for headcount** | 1 | 0, 1 | headcount_flag |
| `available_working_days` | decimal | Weekdays employed × FTE; absence-rate denominator | 22.0 | 0 – 23 | available_working_days |
| `performance_rating` | text | Latest annual rating (carried forward) | Strong | Developing, Good, Not Yet Rated, Outstanding, Strong | performance_rating |
| `manager_employee_id` | integer | Line manager at month end | 2276 | key · 33 NULL | manager_employee_id |
| `leaver_type_row` | text | **Derived.** dim_employee.leaver_type, on the leaving row only | Involuntary | End of Fixed Term, Involuntary, Retirement, Voluntary · 91,532 NULL | dim_employee.leaver_type |
| `leaver_reason_row` | text | **Derived.** dim_employee.leaver_reason, on the leaving row only | Attendance | 15 distinct values · 91,532 NULL | dim_employee.leaver_reason |
| `is_leaver_row` | boolean (1/0) | **Derived.** 1 if month_end_date = EOMONTH(termination_date) | 0 | 0, 1 | month_end_date, dim_employee.termination_date |
| `is_vol_leaver_row` | boolean (1/0) | **Derived.** is_leaver_row AND leaver_type = Voluntary (turnover numerator) | 0 | 0, 1 | is_leaver_row, leaver_type |

## `fact_recruitment`  (2,921 rows × 18 columns)

One row per requisition (one requisition fills one position).

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `requisition_id` | integer | Surrogate key | 1461 | key | requisition_id |
| `location_id` | integer | Site of the vacancy | 3 | key | location_id |
| `job_id` | integer | Job of the vacancy | 11 | key | job_id |
| `recruitment_source` | text | Channel filled through (Internal = existing colleague) | Recruitment Agency | Careers Website, Employee Referral, Internal, Job Board, Recruitment Agency, Social Media | recruitment_source |
| `opened_date` | date | Date opened | 2025-02-19 | 2024-01-01 – 2026-09-29 | opened_date |
| `filled_date` | date | Date offer accepted; NULL if Open/Cancelled | 2025-04-04 | 2024-01-13 – 2026-09-30 · 125 NULL | filled_date |
| `days_to_fill` | integer | Days from opening to accepted offer; NULL if Open/Cancelled | 52 | 4 – 166 · 125 NULL | days_to_fill |
| `status` | text | Filled, Offer Accepted, Open, Cancelled | Filled | Cancelled, Filled, Offer Accepted, Open | status |
| `applications` | integer | Applications received | 44 | 1 – 190 | applications |
| `screened` | integer | Passed screening | 12 | 1 – 25 | screened |
| `interviewed` | integer | Interviewed | 5 | 0 – 14 | interviewed |
| `offers` | integer | Offers made | 1 | 0 – 4 | offers |
| `offers_accepted` | integer | Offers accepted (0/1) | 1 | 0 – 1 | offers_accepted |
| `hired_employee_id` | integer | Colleague who filled it; NULL unless Filled (inactive relationship) | 4175 | key · 152 NULL | hired_employee_id |
| `is_filled` | boolean (1/0) | **Derived.** 1 if status in (Filled, Offer Accepted) | 1 | 0, 1 | status |
| `is_external` | boolean (1/0) | **Derived.** 1 if source ≠ Internal | 1 | 0, 1 | recruitment_source |
| `is_pre_opening` | boolean (1/0) | **Derived.** 1 if opened before the site opened | 0 | 0, 1 | opened_date, dim_location.opened_date |
| `offers_declined` | integer | **Derived.** offers − offers_accepted | 0 | 0 – 4 | offers, offers_accepted |

## `fact_absence`  (7,260 rows × 11 columns)

One row per sickness absence spell.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `absence_id` | integer | Surrogate key | 3631 | key | absence_id |
| `employee_id` | integer | Colleague | 528 | key | employee_id |
| `location_id` | integer | Site on first day of absence | 3 | key | location_id |
| `shift` | text | Shift on first day of absence | Night | Day, Night | shift |
| `start_date` | date | First day (weekday) | 2025-04-15 | 2024-01-01 – 2026-09-30 | start_date |
| `end_date` | date | Last day (weekday); open spells end 2026-09-30 | 2025-06-12 | 2024-01-01 – 2026-09-30 | end_date |
| `duration_working_days` | integer | Weekdays start–end inclusive | 43 | 1 – 45 | duration_working_days |
| `working_days_lost` | decimal | duration × FTE; absence-rate numerator | 43.0 | 0.21 – 45 | working_days_lost |
| `absence_reason` | text | Reason category | Musculoskeletal | Gastrointestinal, Injury, Mental Health, Minor Illness, Musculoskeletal, Other, Respiratory | absence_reason |
| `is_long_term` | boolean (1/0) | 1 if ≥ 20 working days | 1 | 0, 1 | is_long_term |
| `is_open` | boolean (1/0) | 1 if not ended by 2026-09-30 | 0 | 0, 1 | is_open |

## `fact_engagement_survey`  (4,948 rows × 16 columns)

One row per anonymous response; 3 waves. No employee key.

| Column | Type | Description | Example | Allowed values / range | Source column |
|---|---|---|---|---|---|
| `response_id` | integer | Surrogate key | 2475 | key | response_id |
| `survey_wave` | text | Wave label; **text**, never a date | October 2025 | June 2026, October 2024, October 2025 | survey_wave |
| `wave_close_date` | date | Date wave closed | 2025-10-31 | 2024-10-31 – 2026-06-30 | wave_close_date |
| `location_id` | integer | Respondent's site | 20 | key | location_id |
| `survey_group` | text | Reporting group (never < 10 eligible) | Store | Contact Centre, Distribution Centre, Head Office Commercial, Head Office Support and Operations, Head Office Technology, Store | survey_group |
| `tenure_band` | text | Length-of-service band | Less than 1 year | 1 to 2 years, 2 to 5 years, Less than 1 year, More than 5 years | tenure_band |
| `enps_score` | integer | Likelihood to recommend, 0–10 | 3 | 0 – 10 | enps_score |
| `q_rota_hours` | integer | 'My rota and working hours work for me', 1–5 | 5 | 1 – 5 | q_rota_hours |
| `q_fair_pay` | integer | 'I am paid fairly', 1–5 | 4 | 1 – 5 | q_fair_pay |
| `q_career` | integer | 'I can see a future for myself', 1–5 | 5 | 1 – 5 | q_career |
| `q_manager` | integer | 'My manager supports me', 1–5 | 3 | 1 – 5 | q_manager |
| `q_wellbeing` | integer | 'I can manage my workload and wellbeing', 1–5 | 3 | 1 – 5 | q_wellbeing |
| `wave_order` | integer | **Derived.** 1–3, sort-by column for survey_wave | 2 | 1 – 3 | survey_wave |
| `enps_category` | text | **Derived.** Detractor (0–6), Passive (7–8), Promoter (9–10) | Detractor | Detractor, Passive, Promoter | enps_score |
| `site_wave_responses` | integer | **Derived.** Responses for this site in this wave | 27 | 6 – 191 | location_id, survey_wave |
| `is_reportable_site` | boolean (1/0) | **Derived.** 1 if site_wave_responses ≥ 10 (anonymity rule) | 1 | 0, 1 | site_wave_responses |

## Relationships (Power BI model)

| From (many) | To (one) | Active |
|---|---|---|
| `fact_headcount_monthly.month_end_date` | `dim_date.date` | Yes |
| `fact_headcount_monthly.employee_id` | `dim_employee.employee_id` | Yes |
| `fact_headcount_monthly.location_id` | `dim_location.location_id` | Yes |
| `fact_headcount_monthly.job_id` | `dim_job.job_id` | Yes |
| `fact_recruitment.opened_date` | `dim_date.date` | Yes |
| `fact_recruitment.location_id` | `dim_location.location_id` | Yes |
| `fact_recruitment.job_id` | `dim_job.job_id` | Yes |
| `fact_recruitment.hired_employee_id` | `dim_employee.employee_id` | **No** (USERELATIONSHIP) |
| `fact_absence.start_date` | `dim_date.date` | Yes |
| `fact_absence.employee_id` | `dim_employee.employee_id` | Yes |
| `fact_absence.location_id` | `dim_location.location_id` | Yes |
| `fact_engagement_survey.wave_close_date` | `dim_date.date` | Yes |
| `fact_engagement_survey.location_id` | `dim_location.location_id` | Yes |
| `dim_job.grade_id` | `dim_grade.grade_id` | Yes |
| `dim_grade_band.grade_id` | `dim_grade.grade_id` | Yes |
| `dim_employee.location_id` | `dim_location.location_id` | **No** |
| `dim_employee.job_id` | `dim_job.job_id` | **No** |
