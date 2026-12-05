# Raw data (not copied)

The original challenge files are **not** copied or modified. They live one level above `portfolio/`, in the challenge folder:

```
DataDNA Dataset Challenge - 2026-12 - Wealdmere People Analytics/
├── README.md                     ← pack overview, relationships, licence
├── CHALLENGE_BRIEF.md            ← scenario, analysis areas, technical hints
├── docs/DATA_DICTIONARY.md       ← original column dictionary
├── data/                         ← the 9 raw CSVs (read by the notebooks as ../../data/)
│   ├── dim_date.csv              1,004 rows
│   ├── dim_location.csv             64 rows
│   ├── dim_grade.csv                 8 rows
│   ├── dim_job.csv                  57 rows
│   ├── dim_employee.csv          5,492 rows
│   ├── fact_headcount_monthly.csv 94,223 rows
│   ├── fact_recruitment.csv      2,921 rows
│   ├── fact_absence.csv          7,260 rows
│   └── fact_engagement_survey.csv 4,948 rows
└── portfolio/                    ← this project
```

The notebooks read them with the relative path `RAW = Path("../../data")` (from `portfolio/notebooks/`).

**If you publish `portfolio/` as its own GitHub repository**, download the pack from the DataDNA December 2026 challenge and place the nine CSVs in a folder called `data/` next to `portfolio/`, or change `RAW` in the first cell of `01_data_audit.ipynb` and `02_cleaning.ipynb`.

Licence: simulated data released under CC BY 4.0. Credit: "DataDNA December 2026 challenge (synthetic data)".
