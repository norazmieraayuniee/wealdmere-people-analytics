# Build guide: rebuild the dashboard in Power BI Desktop

Target: the 3-page report shown in `dashboard_mock.html` (open it in a browser alongside Power BI). Time needed: about 2–3 hours.

## 0 · Before you start
- Power BI Desktop (any 2025+ release).
- Run `notebooks/02_cleaning.ipynb` and `05_powerbi_prep.ipynb` (already done: the files are in `data/clean/`).
- **File → Options and settings → Options → Current file → Data Load:** clear *Autodetect new relationships after data is loaded* and *Detect column types and headers for unstructured sources*.
- **Report settings:** Canvas = 16:9 (1280 × 720).

## 1 · Import the theme
**View → Themes → Browse for themes →** `theme/powerbi_theme.json`. This sets the "Weald & Mere" palette, the linen page background, white cards with 8 px rounded borders, and Segoe UI text classes. Colour roles are in `theme/palette.md`.

## 2 · Load the data (Power Query)
Follow `power_query_steps.md`:
1. Create the `DataFolder` parameter and the `fnLoadCsv` / `fnToLogical` functions.
2. Create one query per file in `data/clean/` (10 tables): `dim_date`, `dim_location`, `dim_grade`, `dim_grade_band`*, `dim_job`, `dim_employee`, `fact_headcount_monthly`, `fact_recruitment`, `fact_absence`, `fact_engagement_survey`.
   *Either load `dim_grade_band.csv` or build it with the PQ5 unpivot. Do one, not both.*
3. Add the disconnected `Shift` table (PQ6) and an empty `_Measures` table (Home → Enter data).
4. **Close & Apply.**

## 3 · Model (star schema)
**Model view.** Create these relationships (single direction, dimension → fact):

| From (many side) | To (one side) | Active |
|---|---|---|
| `fact_headcount_monthly[month_end_date]` | `dim_date[date]` | ✅ |
| `fact_headcount_monthly[employee_id]` | `dim_employee[employee_id]` | ✅ |
| `fact_headcount_monthly[location_id]` | `dim_location[location_id]` | ✅ |
| `fact_headcount_monthly[job_id]` | `dim_job[job_id]` | ✅ |
| `fact_recruitment[opened_date]` | `dim_date[date]` | ✅ |
| `fact_recruitment[location_id]` | `dim_location[location_id]` | ✅ |
| `fact_recruitment[job_id]` | `dim_job[job_id]` | ✅ |
| `fact_recruitment[hired_employee_id]` | `dim_employee[employee_id]` | ❌ inactive |
| `fact_absence[start_date]` | `dim_date[date]` | ✅ |
| `fact_absence[employee_id]` | `dim_employee[employee_id]` | ✅ |
| `fact_absence[location_id]` | `dim_location[location_id]` | ✅ |
| `fact_engagement_survey[wave_close_date]` | `dim_date[date]` | ✅ |
| `fact_engagement_survey[location_id]` | `dim_location[location_id]` | ✅ |
| `dim_job[grade_id]` | `dim_grade[grade_id]` | ✅ |
| `dim_grade_band[grade_id]` | `dim_grade[grade_id]` | ✅ |
| `dim_employee[location_id]` | `dim_location[location_id]` | ❌ inactive |
| `dim_employee[job_id]` | `dim_job[job_id]` | ❌ inactive |

Then:
- **Mark `dim_date` as date table** (column `date`).
- Sort by column: `dim_date[reset_period]` by `Period Order`; `dim_date[month_name]` by `month_number`; `fact_engagement_survey[survey_wave]` by `wave_order`.
- Hide all `_id` keys and the sort columns from report view.
- Formats: `hourly_rate` Currency £ 2 dp; percentages 1 dp.

**Check before building visuals** (brief's "Getting Started"): a table of `dim_date[year_month]` × `dim_location[site_type]` with `[Month End Headcount Rows]` should show about 1,745–1,812 stores and 536–555 DCs per month.

## 4 · Measures
Create every measure in `dax_measures.md` in `_Measures`, with the display folders shown. Check against the expected values:
`[Vol Turnover Annualised %]` = 29.1% · `[Reset DiD pp]` = −15.9 · `[Absence Rate %]` = 2.71% · `[Median Gender Pay Gap %]` = 6.3%.

## 5 · Page 1: "The Reset"
Layout grid: header row (title + slicer), 6 KPI cards, then a 3-column area (left column spans two rows).

| Visual | Type | Fields | Format |
|---|---|---|---|
| Title | Text box | "Did the Store Rota and Pay Reset work?" + method line | 19 pt Segoe UI Semibold, Charcoal |
| Trend series slicer | Slicer (Tile) | `dim_location[comparison_group]` (filter out Head Office) | Single select off; tiles |
| KPI 1 | Card (new) | `[Vol Turnover Post %]`, filter `comparison_group = Reset (Stores)`; reference label = `[Delta Arrow (lower is better)]` & " vs " & `[Vol Turnover Pre %]` | Callout colour from `[Delta Colour]` |
| KPI 2 | Card | Same, comparator | |
| KPI 3 | Card | `[Reset DiD pp]`; tooltip text: rate ratio 0.62 (0.52–0.73) from the notebook | |
| KPI 4 | Card | `[Stores Improved Label]` | |
| KPI 5 | Card | `[eNPS]`, filters `survey_group = Store`, `survey_wave = October 2025`; label `[eNPS Change vs Previous Wave]` | |
| KPI 6 | Card | Text "r = −0.44" (from notebook 03); subtitle "+10 eNPS ≈ −3.0 pp" | Static: correlation is not a DAX aggregate |
| Turnover trend | Line chart | X `dim_date[month_end_date]` (continuous), Y `[Vol Turnover Rolling 3M %]`, Legend `dim_location[comparison_group]` | Lines 2 px; add an **error band / constant line** or a shaded rectangle shape behind Apr–Jun 2025 labelled *Transition*; Y axis 0–50% |
| Pre vs Post by site type | Clustered bar | Y `dim_location[site_type]`, X `[Vol Turnover Annualised %]`, Legend `dim_date[reset_period]`; visual filter `reset_period ≠ Transition` | Pre = Mist `#9AA5AB`, Post = Mere Blue; data labels on |
| Why store colleagues resigned | Clustered bar | Y `fact_headcount_monthly[leaver_reason_row]` (Top N 6 by `[Vol Leavers]`), X `[Reason Turnover Rate %]`, Legend `reset_period`; page filter `site_type = Store` | Tooltip adds `[Reason Share of Vol Leavers %]` |
| eNPS by wave | Line chart | X `fact_engagement_survey[survey_wave]`, Y `[eNPS]`, Legend: a calculated column grouping `survey_group` into Store / DC + CC / Head Office | Markers on, 0 constant line |
| Store-by-store change | Column chart | X `dim_location[site_name]` sorted by `[Vol Turnover Change pp]` ascending, Y `[Vol Turnover Change pp]`; filter `site_type = Store`, `opened_in_window = False` | Conditional colour: < 0 Mere Blue, > 0 Terracotta; constant line = comparator change (−1.5) |
| Footer | Text box | "Synthetic data, DataDNA December 2026 challenge." | 10 pt Slate, bottom-left |

## 6 · Page 2: "Losing people & hiring"

| Visual | Type | Fields | Format |
|---|---|---|---|
| Channel measure slicer | **Field parameter** (Modeling → New parameter → Fields) | `[First Year Resignation %]`, `[Offer Acceptance %]`, `[Median Days to Fill]` | Tile slicer; drives the channel bar chart |
| KPI cards ×6 | Card | `[Vol Turnover Annualised %]`, `[Share Vol Leavers in Year 1 %]`, `[First Year Resignation %]`, Referral vs Job Board (two cards or a multi-row card), 18–24 `[Vol Turnover Annualised %]` (filter `age_band`), Technology `[Median Days to Fill]` | |
| Tenure at exit | Column chart | X `dim_employee[tenure_band_at_exit]` (sorted by a band-order column), Y `[Vol Leavers (Employee)]` as % of grand total | First three bars Terracotta (conditional on band), rest Mist |
| Channel chart | Bar chart | Y `dim_employee[recruitment_source]` (or `fact_recruitment[recruitment_source]` for acceptance/ttf), X = field parameter | Highlight the best bar in Mere Blue, others Mist |
| Age band | Column chart | X `fact_headcount_monthly[age_band]`, Y `[Vol Turnover Annualised %]` | Plum; constant line = company 29.1% |
| Time to fill | Bar chart | Y `dim_job[job_family]`, X `[Median Days to Fill]` | Conditional: ≥ 38 days Terracotta |
| Channel scorecard | Table | Rows `fact_recruitment[recruitment_source]` (filter `is_external = True`), values `[Filled Requisitions]`, `SUM(offers)`, `[Offer Acceptance %]`, `[Median Days to Fill]`, `[Applications per Hire]`, `[First Year Resignation % (by requisition source)]` | Conditional formatting: background colour scale on the three quality columns (Good teal → Bad brick) |

## 7 · Page 3: "Absence, pay & risk"

| Visual | Type | Fields | Format |
|---|---|---|---|
| Absence view slicer | Field parameter or bookmarks | Bookmarks switch between three bar charts (site × shift, quarter, reason) | Buttons styled as tiles |
| KPI cards ×6 | Card | `[Absence Rate %]`, DC night `[Absence Rate by Shift %]`, Q1 `[Absence Rate %]` (filter `quarter_of_year = 1`), `[Median Gender Pay Gap %]`, adjusted gap (text from notebook: 0.1%, not significant), model lift (text: 2.8×) | |
| Absence by site × shift | Bar chart | Y `dim_location[site_type]` + `Shift[Shift]`, X `[Absence Rate by Shift %]` | Above company rate = Terracotta; constant line at 2.71% |
| Absence by quarter | Column chart | X `dim_date[quarter_of_year]`, Y `[Absence Rate %]` | Highlight Q1 |
| Absence by reason | Bar chart | Y `fact_absence[absence_reason]`, X `[Days Lost]` as % of grand total | Plum |
| Within-grade pay gap | Bar chart | Y `dim_grade[grade_code]`, X `[Median Gender Pay Gap %]` | Axis −6% to +6%; \|gap\| ≥ 2% Terracotta |
| Who works in each grade | Column chart | X `dim_grade[grade_code]`, Y `[% Women (Snapshot)]` | Plum; constant line = overall 53% |
| Risk model | Clustered column | Import `docs/metrics.json` → `model.tiers` (or a small Enter-data table): Tier, Predicted %, Actual % | Predicted Mist, Actual Plum |
| Priorities | Text box | The five priorities from `docs/analysis_findings.md` §Q6 | 11 pt, numbered |

## 8 · Finishing
- **Tooltips:** for every chart add the measure definition and cut to the tooltip ("State your cut" rule from the brief).
- **Accessibility:** alt text on every visual (Format → General → Alt text). Tab order: title → slicer → KPIs → charts. Never rely on colour alone: deltas use ▲/▼ arrows (`Delta Arrow` measure).
- **Survey anonymity:** any site-level eNPS visual uses `[eNPS (Reportable)]`.
- **Footer** on every page: "Synthetic data, DataDNA December 2026 challenge."
- **Navigation:** page navigator buttons at the top right (Insert → Buttons → Navigator → Page navigator), styled like the mock's tabs.
- **Performance:** `fact_headcount_monthly` is 94k rows; import mode is fine. Disable *Auto date/time* (Options → Current file → Data Load) because `dim_date` is marked as the date table.
- Save as `Wealdmere_People_Analytics.pbix` in `dashboard/`.
