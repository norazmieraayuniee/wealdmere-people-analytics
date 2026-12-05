# Power Query steps (M code)

Power Query is used **lightly**, only for shaping that has to survive a refresh inside Power BI. All validation and derived fields (leaver flag, cohort, comparison group, anonymity flag) are done in Python (`notebooks/02_cleaning.ipynb`), so the logic is tested once and stays the same in Python, SQL and DAX.

| # | Step | Tables | Why in Power Query |
|---|---|---|---|
| PQ1 | Shared folder parameter | all | One place to repoint the report at a new data drop |
| PQ2 | Explicit types, including **Text** for `year_month` and `survey_wave` | all | Power BI auto-types these labels as dates and loses "October 2024" (brief's loading warning) |
| PQ3 | 1/0 → True/False | all boolean columns | The CSVs use 1/0 so they load into MySQL; DAX in the brief compares to `TRUE()` |
| PQ4 | `Period Order` sort column | `dim_date` | Sort `reset_period` as Pre → Transition → Post, not alphabetically |
| PQ5 | Unpivot pay bands → `dim_grade_band` | `dim_grade` | Long format for band-vs-pay visuals; refreshes automatically when a new pay year column is added |
| PQ6 | `Shift` disconnected table | new | Lets one slicer drive both unrelated `shift` columns (see DAX `Absence Rate by Shift %`) |

Before loading: **File → Options and settings → Options → Current file → Data Load → clear "Autodetect new relationships after data is loaded"** (brief's instruction).

---

## PQ1 · Folder parameter and a reusable loader

Create a parameter: **Home → Manage Parameters → New**. Name `DataFolder`, type Text, value = full path to `portfolio\data\clean\` (with trailing backslash).

Then create a blank query called `fnLoadCsv` (Home → New Source → Blank Query → Advanced Editor):

```m
// fnLoadCsv: load one star-schema CSV with headers, UTF-8, no type guessing
(fileName as text) as table =>
let
    Source   = Csv.Document(
                   File.Contents(DataFolder & fileName),
                   [Delimiter = ",", Encoding = 65001, QuoteStyle = QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars = true])
in
    Promoted
```

## PQ2 + PQ3 · Typed load per table

Each table is a query that calls `fnLoadCsv`, sets every type **in one Changed Type step**, then converts booleans. Turn off *Detect data type* (Options → Current file → Data Load → "Detect column types and headers for unstructured sources") so Power Query does not add its own step first.

### `dim_date`

```m
let
    Source   = fnLoadCsv("dim_date.csv"),
    Typed    = Table.TransformColumnTypes(Source, {
                   {"date_id", Int64.Type}, {"date", type date}, {"year", Int64.Type},
                   {"quarter_label", type text}, {"quarter_of_year", Int64.Type},
                   {"month_number", Int64.Type}, {"month_name", type text},
                   {"year_month", type text},            // label: must stay TEXT
                   {"month_end_date", type date}, {"is_month_end", Int64.Type},
                   {"uk_financial_year", type text}, {"day_of_week", type text},
                   {"is_weekday", Int64.Type}, {"reset_period", type text}}),
    Bools    = Table.TransformColumns(Typed, {
                   {"is_month_end", each _ = 1, type logical},
                   {"is_weekday",   each _ = 1, type logical}}),
    // PQ4: sort key for reset_period
    PeriodOrder = Table.AddColumn(Bools, "Period Order", each
                   if [reset_period] = "Pre-Reset" then 1
                   else if [reset_period] = "Transition" then 2 else 3, Int64.Type)
in
    PeriodOrder
```
In the model: **Mark as date table** (`date`). Sort `reset_period` by `Period Order`, `month_name` by `month_number`, and (optionally) `year_month` by `month_end_date`.

> **If you load the original raw files instead** and Power Query has already typed `year_month` as Date: click the column's type icon → **Text** → choose **Replace current**, *not* "Add new step". Adding a step turns the converted dates into date text and loses the labels.

### `fact_engagement_survey`

```m
let
    Source = fnLoadCsv("fact_engagement_survey.csv"),
    Typed  = Table.TransformColumnTypes(Source, {
                 {"response_id", Int64.Type},
                 {"survey_wave", type text},          // label: must stay TEXT
                 {"wave_close_date", type date}, {"location_id", Int64.Type},
                 {"survey_group", type text}, {"tenure_band", type text},
                 {"enps_score", Int64.Type}, {"q_rota_hours", Int64.Type}, {"q_fair_pay", Int64.Type},
                 {"q_career", Int64.Type}, {"q_manager", Int64.Type}, {"q_wellbeing", Int64.Type},
                 {"wave_order", Int64.Type}, {"enps_category", type text},
                 {"site_wave_responses", Int64.Type}, {"is_reportable_site", Int64.Type}}),
    Bools  = Table.TransformColumns(Typed, {{"is_reportable_site", each _ = 1, type logical}})
in
    Bools
```
Sort `survey_wave` by `wave_order` so the waves appear Oct 2024 → Oct 2025 → Jun 2026.

### `fact_headcount_monthly`

```m
let
    Source = fnLoadCsv("fact_headcount_monthly.csv"),
    Typed  = Table.TransformColumnTypes(Source, {
                 {"snapshot_id", Int64.Type}, {"month_end_date", type date}, {"employee_id", Int64.Type},
                 {"location_id", Int64.Type}, {"job_id", Int64.Type}, {"shift", type text},
                 {"age_band", type text}, {"tenure_months", Int64.Type},
                 {"contracted_hours_per_week", type number}, {"fte", type number},
                 {"base_salary_fte", Int64.Type}, {"hourly_rate", Currency.Type},
                 {"headcount_flag", Int64.Type}, {"available_working_days", type number},
                 {"performance_rating", type text}, {"manager_employee_id", Int64.Type},
                 {"leaver_type_row", type text}, {"leaver_reason_row", type text},
                 {"is_leaver_row", Int64.Type}, {"is_vol_leaver_row", Int64.Type}}),
    Bools  = Table.TransformColumns(Typed, {
                 {"headcount_flag",    each _ = 1, type logical},
                 {"is_leaver_row",     each _ = 1, type logical},
                 {"is_vol_leaver_row", each _ = 1, type logical}}),
    // empty text → null so ISBLANK works in DAX
    Nulls  = Table.ReplaceValue(Bools, "", null, Replacer.ReplaceValue, {"leaver_type_row", "leaver_reason_row"})
in
    Nulls
```

### Generic pattern for the other tables

Use the same three steps (`fnLoadCsv` → `TransformColumnTypes` → booleans `each _ = 1`). Boolean columns per table:

| Table | Boolean columns | Date columns |
|---|---|---|
| `dim_location` | `is_reset_site`, `opened_in_window` | `opened_date` |
| `dim_job` | `is_manager` | — |
| `dim_employee` | `is_leaver`, `is_voluntary_leaver`, `is_first_year_vol_leaver`, `in_first_year_cohort` | `hire_date`, `termination_date` |
| `fact_recruitment` | `is_filled`, `is_external`, `is_pre_opening` | `opened_date`, `filled_date` |
| `fact_absence` | `is_long_term`, `is_open` | `start_date`, `end_date` |

A helper that converts any list of 1/0 columns, to save typing:

```m
// fnToLogical: convert listed 1/0 columns to true/false
(t as table, cols as list) as table =>
    Table.TransformColumns(t, List.Transform(cols, (c) => {c, each _ = 1, type logical}))
```
Usage: `Bools = fnToLogical(Typed, {"is_filled", "is_external", "is_pre_opening"})`.

## PQ5 · Unpivot pay bands → `dim_grade_band`

Reference the `dim_grade` query (right-click → **Reference**) and rename it `dim_grade_band`:

```m
let
    Source     = dim_grade,
    KeepBands  = Table.SelectColumns(Source,
                    {"grade_id"} & List.Select(Table.ColumnNames(Source), each Text.StartsWith(_, "band_"))),
    Unpivoted  = Table.UnpivotOtherColumns(KeepBands, {"grade_id"}, "band_column", "amount"),
    // band_min_2025_26 -> bound = "min", pay_year = "2025/26"
    AddBound   = Table.AddColumn(Unpivoted, "bound", each Text.BetweenDelimiters([band_column], "_", "_"), type text),
    AddYear    = Table.AddColumn(AddBound, "pay_year", each
                    let p = Text.Split([band_column], "_") in p{2} & "/" & p{3}, type text),
    Pivoted    = Table.Pivot(Table.RemoveColumns(AddYear, {"band_column"}), {"min", "max"}, "bound", "amount"),
    Renamed    = Table.RenameColumns(Pivoted, {{"min", "band_min"}, {"max", "band_max"}}),
    Typed      = Table.TransformColumnTypes(Renamed, {{"grade_id", Int64.Type}, {"band_min", Int64.Type}, {"band_max", Int64.Type}})
in
    Typed
```
Result: 32 rows (8 grades × 4 pay years). Relate `dim_grade_band[grade_id]` → `dim_grade[grade_id]` (many-to-one). Because the step uses `UnpivotOtherColumns` and selects columns by prefix, a new `band_min_2027_28` column is picked up on refresh with no edit. The Python mirror is in `05_powerbi_prep.ipynb` (used for SQL).

## PQ6 · Disconnected `Shift` table

```m
let
    Source = #table(type table [Shift = text], {{"Day"}, {"Night"}})
in
    Source
```
No relationships. Use `Shift[Shift]` in the absence-by-shift visual or slicer with the `Absence Rate by Shift %` measure.

## Refresh checklist
1. Re-run notebooks `02` and `05` on a new data drop. They fail loudly if a key or rule breaks.
2. In Power BI: **Home → Refresh**. No query needs editing unless a new column is added.
3. Check the card values against `docs/metrics.json` (expected values are listed in `dax_measures.md`).
