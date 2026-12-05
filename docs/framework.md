# Project framework: Wealdmere People Analytics, Year-End Review

> Synthetic data, DataDNA December 2026 challenge. Wealdmere Group is a fictional UK home and living retailer.

Visual version: [`framework_diagram.html`](framework_diagram.html)

## 1. Problem statement

In April 2025 Wealdmere introduced the **Store Rota and Pay Reset** for store colleagues: rotas published four weeks ahead, a guaranteed 16-hour minimum for part-time staff, and store pay moved above the National Living Wage uprating. Distribution centres, the contact centre and head office were not included. Before writing the **2027 people plan**, the People Director needs an evidence-led review of January 2024 to September 2026 that answers:

> *Did the reset work, where are we losing people, which hiring channels deserve investment, where is sickness absence highest, and is the gender pay gap a fairness issue or a structure issue?*

Every finding must have a measured number and say how it was measured, because the readers make pay, staffing and hiring decisions.

## 2. Stakeholders: who uses the dashboard

| Stakeholder | What they decide | What they need from this project |
|---|---|---|
| **People Director** (primary) | Keep, change or extend the reset; 2027 priorities | Executive summary, reset verdict with a control group, ranked priorities |
| Retail Operations Director | Store staffing and rota policy | Store-by-store turnover change, store eNPS as an early warning |
| Talent Acquisition Lead | Channel budget and process | Time to fill, offer acceptance, first-year retention by channel |
| Logistics / DC General Managers | Shift patterns, wellbeing support | Night-shift absence, absence by quarter and reason |
| Reward & Inclusion Lead | Pay structure, gender pay reporting | Median gap, within-grade gap, gender mix by grade |
| Finance Business Partner | Cost of turnover and of the reset | Turnover and headcount numbers with clear definitions |

## 3. Business questions and KPIs

| # | Business question | KPI(s) | Definition |
|---|---|---|---|
| **Q1** | Did the Store Rota and Pay Reset work? | **Annualised voluntary turnover** | 100 × 12 × voluntary leaving rows ÷ month-end headcount rows (`headcount_flag = TRUE`). A *leaving row* is the colleague's snapshot for the month containing `termination_date` |
| | | **Difference-in-differences (DiD)** | (Store Post − Store Pre) − (Comparator Post − Comparator Pre), in pp. Pre = Jan 2024–Mar 2025, Post = Jul 2025–Sep 2026, Transition excluded. Comparator = Distribution Centres + Contact Centre |
| | | Leaving-reason mix | Share (and annualised rate) of store voluntary leavers by `leaver_reason`, Pre vs Post |
| | | **eNPS** | % responses scoring 9–10 − % scoring 0–6 (−100 to +100). Site-level only where ≥ 10 responses |
| | | eNPS → turnover link | Correlation between store eNPS at a wave and that store's turnover in the following 6 months |
| **Q2** | Where are we losing people? | Share of voluntary leavers in year 1 | Voluntary leavers with `termination_date − hire_date < 365` days ÷ all voluntary leavers |
| | | **First-year resignation rate by source** | Cohort hired 1 Jan 2024–30 Sep 2025: voluntary leavers within 365 days ÷ hires |
| | | Voluntary turnover by age band | As Q1, grouped by `fact_headcount_monthly.age_band` |
| **Q3** | Which recruitment channels should we invest in? | **Median time to fill** | Median `days_to_fill`, requisitions with status Filled or Offer Accepted |
| | | **Offer acceptance rate** | Σ offers_accepted ÷ Σ offers, external sources only (Internal excluded) |
| | | Channel scorecard | Acceptance + median time to fill + first-year resignation, ranked |
| **Q4** | Where is sickness absence highest? | **Absence rate** | Σ working_days_lost ÷ Σ available_working_days (both FTE-adjusted), by site type, shift (each table on its own `shift`) and quarter of year |
| **Q5** | Is the gender pay gap a fairness or a structure issue? | **Median gender pay gap** | (median male − median female `hourly_rate`) ÷ median male, snapshot 30 Apr 2026, `headcount_flag = TRUE`. Base pay only, so not the statutory figure |
| | | Within-grade gap | Same calculation inside each grade |
| | | Adjusted gap | Female coefficient in OLS of log hourly pay on gender + grade (+ site type, shift) |
| **Q6** | What should the 2027 plan prioritise? | Synthesis | Priorities ranked by size of measured effect and how actionable they are |

## 4. Success criteria

1. Every headline number is **reproducible**: the measure, filter and period are stated, and Python, SQL and DAX give the same value (checked in `05_powerbi_prep.ipynb`).
2. The reset verdict uses a **control group** and a significance test, not a before/after comparison on its own.
3. Each of Q1–Q5 has a one-sentence answer, the evidence, and a recommended action (`analysis_findings.md`).
4. Survey anonymity is respected (no site result under 10 responses).
5. A People Director can read the 3-page dashboard in under 5 minutes and leave with the five priorities.
6. Limitations are stated plainly: correlation is not cause, the data is synthetic, base pay is not statutory pay.

## 5. Framework by stage (Data Analyst process × CRISP-DM)

| DA stage | CRISP-DM phase | What happens in this project | Tool | Output file |
|---|---|---|---|---|
| **Ask** | Business Understanding | Turn the brief into 5 business questions, KPIs with definitions, stakeholders and success criteria; choose the difference-in-differences design for the reset | Markdown | `docs/framework.md`, `docs/framework_diagram.html` |
| **Prepare** | Data Understanding | Audit all 9 tables: shape, types, nulls, PK/FK integrity, business-rule checks, edge cases (BOM, month-end leavers, small survey cells, pre-opening requisitions) | Python (pandas) | `notebooks/01_data_audit.ipynb` |
| **Process** | Data Preparation | Type and validate all tables; derive the leaver flag, tenure at exit, first-year cohort, comparison groups, recruitment flags, eNPS category and anonymity flag; build the star schema; unpivot pay bands; set text and boolean types for Power BI | Python + Power Query + SQL | `notebooks/02_cleaning.ipynb`, `notebooks/05_powerbi_prep.ipynb`, `data/clean/*.csv`, `docs/cleaning_log.md`, `dashboard/power_query_steps.md`, `sql/01_create_schema.sql`, `sql/02_load_data.sql` |
| **Analyze** | Modeling | Answer Q1–Q5 with statistical tests (Poisson DiD, Wilcoxon, χ², Kruskal–Wallis, bootstrap, OLS); build a first-year resignation risk model (logistic regression vs gradient boosting vs baselines); write one SQL query per question | Python (scipy, statsmodels, scikit-learn), SQL | `notebooks/03_eda_analysis.ipynb`, `notebooks/04_modeling.ipynb`, `sql/03_analysis_queries.sql` |
| **Share** | Evaluation | Check the numbers agree across Python, SQL and the dashboard; build the 3-page Power BI report mock, DAX measures and theme; write the findings with limitations | Power BI (mock in HTML), DAX, Markdown | `dashboard/dashboard_mock.html`, `dashboard/dax_measures.md`, `theme/powerbi_theme.json`, `docs/analysis_findings.md` |
| **Act** | Deployment | Five ranked priorities for the 2027 plan, a build guide so the report can be refreshed monthly, a monitoring query (rolling turnover), and the risk model as an onboarding-support tool | Power BI, SQL | `dashboard/build_guide.md`, `docs/analysis_findings.md` §6, `README.md` |

## 6. Data assets (audit summary)

| File | Type | Size / rows × cols | What it contains | Role in project | Notes |
|---|---|---|---|---|---|
| `data/fact_headcount_monthly.csv` | CSV | 8.3 MB · 94,223 × 16 | One row per colleague per month employed | **Primary data** | Source of turnover (no leaver flag: derived), pay snapshot, absence denominator |
| `data/dim_employee.csv` | CSV | 0.6 MB · 5,492 × 15 | One row per colleague: gender, hire/termination, leaver type/reason, source | **Primary data** (joined) | Latest-record site/job only; manager self-reference |
| `data/fact_recruitment.csv` | CSV | 0.2 MB · 2,921 × 14 | One row per requisition, funnel counts | Supporting data | 125 open/cancelled without fill dates (structural nulls) |
| `data/fact_absence.csv` | CSV | 0.5 MB · 7,260 × 11 | One row per sickness spell | Supporting data | Spells attributed to start date; open spells cut at 30 Sep 2026 |
| `data/fact_engagement_survey.csv` | CSV | 0.3 MB · 4,948 × 12 | Anonymous responses, 3 waves | Supporting data | No employee key; 15 of 191 site-waves < 10 responses |
| `data/dim_date.csv` | CSV | 0.1 MB · 1,004 × 14 | Calendar with `reset_period` | Join/lookup | `year_month` must stay text |
| `data/dim_location.csv` | CSV | 4 KB · 64 × 8 | Sites: type, region, format | Join/lookup | 60 stores, 2 DCs, 1 CC, 1 HO; 1 store opened in window |
| `data/dim_job.csv` | CSV | 3 KB · 57 × 5 | Jobs, family, grade | Join/lookup | |
| `data/dim_grade.csv` | CSV | 1 KB · 8 × 11 | Grades and pay bands by pay year | Join/lookup | Wide bands → unpivoted |
| `README.md` | Markdown | 4 KB | Pack overview, relationships, licence | Documentation | Relationship list used as the model spec |
| `CHALLENGE_BRIEF.md` | Markdown | 19 KB | Scenario, analysis areas, technical hints | Documentation (brief) | Defines KPIs (turnover, eNPS, absence, pay gap) |
| `docs/DATA_DICTIONARY.md` | Markdown | 14 KB | Every column, units, allowed values | Documentation (data dictionary) | Extended in `docs/data_dictionary.md` |

**What else the folder supports (beyond the brief):** difference-in-differences with a significance test; store eNPS as a *leading* indicator of turnover; reason-specific turnover *rates* (not only shares); a first-year resignation risk model; adjusted (regression) pay gap; pay-quartile gender mix; reset effect on first-year resignation of store hires; management hierarchy via `manager_employee_id` (PATH) for later work.

**What is missing and the workaround:** no leaver flag (derived from `termination_date`); no employee key in the survey (site-level analysis only, with the anonymity rule); no shift premiums or bonus (base-pay gap, stated as not statutory); no cost data (turnover cost not estimated); bank holidays not removed from working days (accepted, applies equally to all groups).

## 7. Data Science applicability (A3 decision)

**Applies: classification.** There is a meaningful target, `is_first_year_vol_leaver`, with 1,920 cohort hires (≫ 200 rows) and 44% positives. Plan carried out in `04_modeling.ipynb`: day-one features only; baselines (base rate, source-only logistic); regularised logistic regression vs gradient boosting; stratified 75/25 split + 5-fold CV; ROC-AUC primary, PR-AUC, Brier, top-20% capture; odds ratios and permutation importance; risk tiers; fairness note.

A time-series forecast was considered and **not** done. Thirty-three monthly points with a structural break (the reset) in the middle is too short and too disrupted for a credible forecast. The rolling-turnover monitoring query is used instead.

## 8. Cleaning split (A5 decision)

| Step | Python | Power Query |
|---|---|---|
| Remove BOM, empty → null, type every column, assert keys and FKs | ✅ `02_cleaning` | (types re-applied on import) |
| Derive leaver flag, tenure at exit, first-year cohort, comparison group, recruitment flags, eNPS category, anonymity flag | ✅ heavy/complex logic | |
| Star-schema export with booleans as 1/0 | ✅ `05_powerbi_prep` | |
| Force `year_month` and `survey_wave` to **Text** (Replace current), sort-by columns | | ✅ refresh-friendly |
| 1/0 → True/False for boolean columns | | ✅ |
| Unpivot `dim_grade` bands → `dim_grade_band` | mirrored for SQL | ✅ |
| Calculated columns (e.g. `Period Order`, `Is Pre/Post`) | | ✅ |

Power Query is used **lightly**, only for steps that must survive a refresh inside Power BI. All the analytical logic lives in Python, so it is tested and version-controlled.
