# Wealdmere People Analytics: Did the Store Rota & Pay Reset Work?

**A people-analytics review of 33 months of HR data. It tests whether a store pay-and-rota change cut turnover, finds where and why colleagues leave, ranks hiring channels, maps sickness absence, and explains the gender pay gap, ending in five priorities for the 2027 people plan.**

![Python](https://img.shields.io/badge/Python-pandas%20·%20statsmodels%20·%20scikit--learn-2B78A8)
![SQL](https://img.shields.io/badge/SQL-MySQL%208%20·%20CTEs%20·%20window%20functions-D2742F)
![Power BI](https://img.shields.io/badge/Power%20BI-DAX%20·%20Power%20Query-9C5FA6)
![Stats](https://img.shields.io/badge/Stats-DiD%20·%20Poisson%20GLM%20·%20OLS-4E9A6E)

> **Synthetic data, DataDNA December 2026 challenge.** Wealdmere Group is a fictional UK home and living retailer. Figures are simulated around UK benchmarks and describe no real organisation.

---

## Business problem

In April 2025 Wealdmere introduced the **Store Rota and Pay Reset** for store colleagues: rotas four weeks ahead, a 16-hour minimum for part-timers, and pay above the National Living Wage uprating. Distribution centres, the contact centre and head office did not get it. Before the 2027 people plan, the People Director asked:

1. **Did the reset work?**
2. **Where are we losing people?**
3. **Which recruitment channels deserve investment?**
4. **Where is sickness absence highest?**
5. **Is the gender pay gap a fairness issue or a structure issue?**

## Framework

Data Analyst process (Ask → Act) mapped to CRISP-DM. Full write-up: [`docs/framework.md`](docs/framework.md) · interactive diagram: [`docs/framework_diagram.html`](docs/framework_diagram.html)

![Framework](docs/figures/framework_diagram.png)

## Key insights

- **The reset worked.** Store voluntary turnover fell from **41.8% to 24.4%** a year, while sites without the reset moved only from 27.3% to 25.9%. That is a **−15.9 pp difference-in-differences** (Poisson rate ratio 0.62, 95% CI 0.52–0.73). Turnover fell in **49 of 59 stores**.
- **It worked for the reasons it targeted.** Pay-driven exits fell from 11.6% to 3.3% a year and hours-driven exits from 10.6% to 3.3%. Store eNPS rose from **−11.3 to +7.2**. **Career progression is now the #1 reason** store colleagues leave (30.3%).
- **Half of all leavers go in year 1, and the hiring channel predicts it.** **52.4%** of voluntary leavers left within a year. First-year resignation is **20.7%** for Employee Referral hires vs **53.7%** for Job Board hires (2.6×).
- **Absence is a night-shift and winter problem.** DC night shift loses **5.80%** of working days vs **2.71%** company-wide. Q1 is the worst quarter (3.33%). Long-term spells are 10% of spells but 41% of days lost.
- **The 6.3% gender pay gap is structural.** Within the same grade the gap is about **0%** (adjusted −0.09%, p = 0.30), and grade explains 98% of it. Women are 65% of the lowest grade; DCs are 19% female.
- **Data science:** a logistic-regression first-year-resignation model (test ROC-AUC 0.65) flags a top-risk fifth of new hires who resign at **64%**, against 23% for the lowest-risk fifth (**2.8×**).

Full answers, evidence, tests and limitations: [`docs/analysis_findings.md`](docs/analysis_findings.md)

## Dashboard preview

Three-page Power BI report mock built from the cleaned data: [`dashboard/dashboard_mock.html`](dashboard/dashboard_mock.html) (open in a browser; tabs, slicers and tooltips work).

| The Reset | Losing people & hiring | Absence, pay & risk |
|---|---|---|
| ![Page 1](docs/figures/dashboard_page1.png) | ![Page 2](docs/figures/dashboard_page2.png) | ![Page 3](docs/figures/dashboard_page3.png) |

Rebuild it in Power BI Desktop with [`dashboard/build_guide.md`](dashboard/build_guide.md), [`dashboard/dax_measures.md`](dashboard/dax_measures.md), [`dashboard/power_query_steps.md`](dashboard/power_query_steps.md) and the theme [`theme/powerbi_theme.json`](theme/powerbi_theme.json).

## Methods at a glance

| Question | Measure | Method |
|---|---|---|
| Reset | Annualised voluntary turnover (leavers ÷ month-end headcount × 12) | Difference-in-differences vs DC + CC; Poisson GLM with exposure offset and site-clustered SEs; Wilcoxon across stores; χ² on reasons; bootstrap eNPS CI; eNPS → next-6-month turnover correlation |
| Losing people | Year-1 share of leavers; first-year resignation (fair cohort hired ≤ Sep 2025) | χ² by source; turnover by age band on the monthly row |
| Recruitment | Median days to fill; offer acceptance | Kruskal–Wallis; χ²; channel scorecard |
| Absence | Days lost ÷ days available (FTE) | Site type × shift, quarter of year; cluster bootstrap night vs day |
| Pay gap | Median base hourly gap at 30 Apr 2026 | Within-grade medians; OLS on log pay with grade fixed effects; pay-quartile mix |
| Model | First-year voluntary resignation | Logistic regression vs gradient boosting vs 2 baselines; ROC-AUC, PR-AUC, Brier, calibration, permutation importance |

**Turnover without a leaver flag:** the source has none, so a *leaving row* is the monthly snapshot in the month of `termination_date` (`is_vol_leaver_row`, built in `02_cleaning`). Python, SQL and DAX all use this one definition, and notebook 05 checks that they agree.

## Repository structure

```
portfolio/
├── README.md
├── requirements.txt
├── data/
│   ├── raw/README.md              ← where the original files are (never copied or changed)
│   └── clean/                     ← star schema: dim_* and fact_* CSVs (+ cleaned/ staging tables)
├── notebooks/
│   ├── 01_data_audit.ipynb        ← profile, PK/FK, business rules, edge cases
│   ├── 02_cleaning.ipynb          ← typing, assertions, leaver flag, cohort; writes cleaning_log.md
│   ├── 03_eda_analysis.ipynb      ← Q1–Q5 with tests; writes docs/metrics.json + figures
│   ├── 04_modeling.ipynb          ← first-year resignation risk model
│   └── 05_powerbi_prep.ipynb      ← star-schema export + SQL smoke test on SQLite
├── sql/
│   ├── 01_create_schema.sql       ← MySQL DDL
│   ├── 02_load_data.sql           ← LOAD DATA LOCAL INFILE
│   └── 03_analysis_queries.sql    ← 13 queries, one+ per question
├── docs/
│   ├── framework.md · framework_diagram.html
│   ├── cleaning_log.md · data_dictionary.md
│   ├── analysis_findings.md · interview_prep.md
│   ├── metrics.json               ← single source of truth for every number
│   └── figures/
├── dashboard/
│   ├── dashboard_mock.html · dax_measures.md
│   ├── power_query_steps.md · build_guide.md
└── theme/
    ├── powerbi_theme.json · palette.md
```

## How to run

```bash
# 1. Python 3.12 environment
pip install -r requirements.txt

# 2. Run the notebooks in order (VS Code: "Run All", or headless):
cd notebooks
jupyter nbconvert --to notebook --execute --inplace 01_data_audit.ipynb 02_cleaning.ipynb \
    03_eda_analysis.ipynb 04_modeling.ipynb 05_powerbi_prep.ipynb
```

The notebooks read the raw files from `../../data/` (the challenge folder that contains `portfolio/`; see [`data/raw/README.md`](data/raw/README.md)).

**MySQL:** run `sql/01_create_schema.sql`, then `02_load_data.sql` (needs `local_infile`; start the client from `portfolio/`), then `03_analysis_queries.sql`.

**Power BI:** follow [`dashboard/build_guide.md`](dashboard/build_guide.md).

## Limitations

- **Synthetic data:** the methods transfer, the numbers don't.
- **Association, not proof:** DiD relies on parallel trends. The comparator is only 3 sites, and store turnover was already easing just before rollout.
- **Small units:** single-store rates (18–40 colleagues), Technology time-to-fill (32 requisitions) and senior grades are noisy.
- **Pay** is base pay only (no premiums or bonus), so this is not the statutory gender pay gap.
- **Absence** spells still open at 30 Sep 2026 are cut off, which understates 2026 Q3.
- **Model:** AUC 0.65 is fit for targeting support, not for decisions about individuals. Age must never be used for selection.

## Author

**[@norazmieraayuniee](https://github.com/norazmieraayuniee)** · Data Analyst / Data Scientist · Portfolio project for the DataDNA December 2026 challenge.

*Data: "DataDNA December 2026 challenge (synthetic data)", CC BY 4.0.*
