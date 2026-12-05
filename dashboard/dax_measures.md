# DAX measures

Every measure used in `dashboard_mock.html`. Create them in a dedicated **`_Measures`** table (Home → Enter data → one empty column → load, then hide the column). Folders in brackets are the suggested *Display folder*.

Model assumptions (see `build_guide.md`):
- Booleans were converted to True/False in Power Query (`power_query_steps.md`).
- `fact_headcount_monthly[is_vol_leaver_row]` was built in Python. The brief's original `RELATED`-based leaver measure is also given (measure 2b), so the report still works if you load the raw files instead.
- Relationships are exactly as in the brief, with the three inactive ones kept **inactive**.

Expected values (full period, no filters) are given so you can check the build against `docs/metrics.json`.

---

## 1 · Headcount  [Headcount]

```dax
Month End Headcount Rows =
CALCULATE (
    COUNTROWS ( fact_headcount_monthly ),
    fact_headcount_monthly[headcount_flag] = TRUE ()
)
```
Colleague-months employed on the last day of the month. Sums across months, so use it as a denominator, not as "headcount".

```dax
Average Headcount =
DIVIDE (
    [Month End Headcount Rows],
    DISTINCTCOUNT ( fact_headcount_monthly[month_end_date] )
)
```
Average month-end headcount over the months in context. *Expected: 2,776.*

```dax
Headcount (Latest Month) =
VAR _last = MAX ( fact_headcount_monthly[month_end_date] )
RETURN
    CALCULATE ( [Month End Headcount Rows], fact_headcount_monthly[month_end_date] = _last )
```
Month-end headcount for the last month in context, the correct figure for a card.

## 2 · Turnover  [Turnover]

```dax
Vol Leavers =
CALCULATE (
    COUNTROWS ( fact_headcount_monthly ),
    fact_headcount_monthly[is_vol_leaver_row] = TRUE ()
)
```
**2a.** Voluntary leaving rows (snapshot in the month of `termination_date`, leaver type Voluntary). Uses the flag built in `02_cleaning.ipynb`. *Expected: 2,224.*

```dax
Vol Leavers (brief method) =
CALCULATE (
    COUNTROWS ( fact_headcount_monthly ),
    FILTER (
        fact_headcount_monthly,
        fact_headcount_monthly[month_end_date]
            = EOMONTH ( RELATED ( dim_employee[termination_date] ), 0 )
    ),
    dim_employee[leaver_type] = "Voluntary"
)
```
**2b.** Same result computed directly from `dim_employee`, the challenge's reference definition. Use it to prove that 2a is correct.

```dax
Vol Turnover Annualised % =
DIVIDE ( [Vol Leavers], [Month End Headcount Rows] ) * 12
```
Leavers per colleague-month × 12. Format as **Percentage, 1 dp**. *Expected: 29.1%.*

```dax
All Leavers =
CALCULATE (
    COUNTROWS ( fact_headcount_monthly ),
    fact_headcount_monthly[is_leaver_row] = TRUE ()
)

Total Turnover Annualised % =
DIVIDE ( [All Leavers], [Month End Headcount Rows] ) * 12
```
All leaver types (voluntary, involuntary, retirement, end of contract), for context.

## 3 · Reset evaluation  [Reset]

```dax
Vol Turnover Pre % =
CALCULATE ( [Vol Turnover Annualised %], dim_date[reset_period] = "Pre-Reset" )

Vol Turnover Post % =
CALCULATE ( [Vol Turnover Annualised %], dim_date[reset_period] = "Post-Reset" )

Vol Turnover Change pp =
( [Vol Turnover Post %] - [Vol Turnover Pre %] ) * 100
```
Pre vs Post for whatever site/group is in context (Transition excluded by design). Stores: 41.8% → 24.4% = **−17.4 pp**.

```dax
Reset DiD pp =
VAR _store =
    CALCULATE ( [Vol Turnover Change pp], dim_location[comparison_group] = "Reset (Stores)" )
VAR _comp =
    CALCULATE ( [Vol Turnover Change pp], dim_location[comparison_group] = "Comparator (DC + CC)" )
RETURN
    _store - _comp
```
Difference-in-differences: store change minus comparator change. *Expected: −15.9 pp.* (The Poisson CI comes from the notebook and is shown as text on the card tooltip.)

```dax
Stores Improved =
COUNTROWS (
    FILTER (
        CALCULATETABLE (
            VALUES ( dim_location[site_name] ),
            dim_location[site_type] = "Store",
            dim_location[opened_in_window] = FALSE ()
        ),
        [Vol Turnover Change pp] < 0
    )
)

Stores Evaluated =
CALCULATE (
    DISTINCTCOUNT ( dim_location[site_name] ),
    dim_location[site_type] = "Store",
    dim_location[opened_in_window] = FALSE ()
)

Stores Improved Label = [Stores Improved] & " / " & [Stores Evaluated]
```
"Turnover fell in 49 / 59 stores" card.

```dax
Vol Turnover Rolling 3M % =
VAR _end = MAX ( dim_date[month_end_date] )
VAR _start = EOMONTH ( _end, -3 ) + 1
RETURN
    CALCULATE (
        [Vol Turnover Annualised %],
        REMOVEFILTERS ( dim_date ),
        DATESBETWEEN ( dim_date[date], _start, _end )
    )
```
3-month rolling turnover for the trend line (x-axis = `dim_date[month_end_date]`).

```dax
Reason Turnover Rate % =
DIVIDE (
    [Vol Leavers],
    CALCULATE ( [Month End Headcount Rows], REMOVEFILTERS ( fact_headcount_monthly[leaver_reason_row] ) )
) * 12
```
Reason-specific annualised turnover. The denominator ignores the reason filter (headcount rows have no reason), so the reason rates add up to the total rate. Put `fact_headcount_monthly[leaver_reason_row]` on the axis and `dim_date[reset_period]` in the legend.

```dax
Reason Share of Vol Leavers % =
DIVIDE (
    [Vol Leavers],
    CALCULATE ( [Vol Leavers], REMOVEFILTERS ( fact_headcount_monthly[leaver_reason_row] ) )
)
```
Share of voluntary leavers by reason within the current period/site (tooltip).

## 4 · Engagement  [Engagement]

```dax
Survey Responses = COUNTROWS ( fact_engagement_survey )

eNPS =
VAR _n = [Survey Responses]
VAR _prom = CALCULATE ( [Survey Responses], fact_engagement_survey[enps_score] >= 9 )
VAR _detr = CALCULATE ( [Survey Responses], fact_engagement_survey[enps_score] <= 6 )
RETURN
    IF ( _n > 0, ( _prom - _detr ) / _n * 100 )
```
% promoters − % detractors, −100 to +100 (whole number format, 1 dp). *Expected Store, Oct 2025: +7.2.*

```dax
eNPS (Reportable) =
VAR _n = [Survey Responses]
RETURN
    IF (
        ISINSCOPE ( dim_location[site_name] ) && _n < 10,
        BLANK (),
        [eNPS]
    )
```
Use on any **site-level** visual: hides sites with fewer than 10 responses in the wave (anonymity rule).

```dax
eNPS Change vs Previous Wave =
VAR _cur = SELECTEDVALUE ( fact_engagement_survey[wave_order] )
RETURN
    [eNPS]
        - CALCULATE (
            [eNPS],
            REMOVEFILTERS ( fact_engagement_survey[survey_wave] ),
            fact_engagement_survey[wave_order] = _cur - 1
        )
```
Store: +18.5 between Oct 2024 and Oct 2025.

```dax
Avg Rota & Hours Score = AVERAGE ( fact_engagement_survey[q_rota_hours] )
Avg Fair Pay Score     = AVERAGE ( fact_engagement_survey[q_fair_pay] )
```
Survey items behind the eNPS change (1–5).

## 5 · Early leavers  [Losing people]

```dax
Cohort Hires =
CALCULATE ( COUNTROWS ( dim_employee ), dim_employee[in_first_year_cohort] = TRUE () )

First Year Resignations =
CALCULATE (
    COUNTROWS ( dim_employee ),
    dim_employee[in_first_year_cohort] = TRUE (),
    dim_employee[is_first_year_vol_leaver] = TRUE ()
)

First Year Resignation % = DIVIDE ( [First Year Resignations], [Cohort Hires] )
```
Fair-cohort first-year resignation rate. Slice by `dim_employee[recruitment_source]`. *Expected: 43.7% overall; Referral 20.7%, Job Board 53.7%.*

```dax
Vol Leavers (Employee) =
CALCULATE ( COUNTROWS ( dim_employee ), dim_employee[is_voluntary_leaver] = TRUE () )

Share Vol Leavers in Year 1 % =
DIVIDE (
    CALCULATE ( [Vol Leavers (Employee)], dim_employee[tenure_days_at_exit] < 365 ),
    [Vol Leavers (Employee)]
)
```
*Expected: 52.4%.* For the tenure-at-exit chart, put `dim_employee[tenure_band_at_exit]` on the axis and use `[Vol Leavers (Employee)]` with *Show value as → Percent of grand total*.

```dax
Source Spread pp =
VAR _t =
    ADDCOLUMNS ( VALUES ( dim_employee[recruitment_source] ), "@r", [First Year Resignation %] )
RETURN
    ( MAXX ( _t, [@r] ) - MINX ( _t, [@r] ) ) * 100
```
Best-to-worst gap across sources (33.0 pp).

## 6 · Recruitment  [Recruitment]

```dax
Filled Requisitions =
CALCULATE ( COUNTROWS ( fact_recruitment ), fact_recruitment[is_filled] = TRUE () )

Median Days to Fill =
CALCULATE ( MEDIAN ( fact_recruitment[days_to_fill] ), fact_recruitment[is_filled] = TRUE () )
```
Median, not mean, because days are right-skewed. *Expected: Store Operations 19, Technology 62.*

```dax
Offer Acceptance % =
CALCULATE (
    DIVIDE ( SUM ( fact_recruitment[offers_accepted] ), SUM ( fact_recruitment[offers] ) ),
    fact_recruitment[is_external] = TRUE ()
)
```
External channels only. *Expected: Employee Referral 91.9%.*

```dax
Applications per Hire =
DIVIDE ( SUM ( fact_recruitment[applications] ), SUM ( fact_recruitment[offers_accepted] ) )
```

```dax
First Year Resignation % (by requisition source) =
CALCULATE (
    [First Year Resignation %],
    TREATAS ( VALUES ( fact_recruitment[recruitment_source] ), dim_employee[recruitment_source] )
)
```
Lets the channel scorecard table (rows = `fact_recruitment[recruitment_source]`) show the retention measure from `dim_employee` without a physical relationship.

```dax
Hired Colleague Count =
CALCULATE (
    DISTINCTCOUNT ( fact_recruitment[hired_employee_id] ),
    USERELATIONSHIP ( fact_recruitment[hired_employee_id], dim_employee[employee_id] )
)
```
Example of using the **inactive** relationship, e.g. to slice requisitions by the hired colleague's gender.

## 7 · Absence  [Absence]

```dax
Days Lost = SUM ( fact_absence[working_days_lost] )

Days Available = SUM ( fact_headcount_monthly[available_working_days] )

Absence Rate % = DIVIDE ( [Days Lost], [Days Available] )
```
*Expected company rate: 2.71%.* Works by site type, region and quarter because both facts relate to `dim_location` and `dim_date`.

```dax
Absence Rate by Shift % =
VAR _shift = SELECTEDVALUE ( Shift[Shift] )
RETURN
    DIVIDE (
        CALCULATE ( [Days Lost], fact_absence[shift] = _shift ),
        CALCULATE ( [Days Available], fact_headcount_monthly[shift] = _shift )
    )
```
The two `shift` columns are not related, so each fact is filtered by its own column. Needs a disconnected table: `Shift = DATATABLE ( "Shift", STRING, { { "Day" }, { "Night" } } )`. *Expected: Night 5.80%, Day 2.41%.*

```dax
Absence vs Company pp =
( [Absence Rate %]
    - CALCULATE ( [Absence Rate %], REMOVEFILTERS ( dim_location ), REMOVEFILTERS ( dim_date ) ) ) * 100
```

```dax
Long-term Share of Days Lost % =
DIVIDE ( CALCULATE ( [Days Lost], fact_absence[is_long_term] = TRUE () ), [Days Lost] )
```
*Expected: 41.4%.*

## 8 · Pay  [Pay]

```dax
Pay Snapshot Date = DATE ( 2026, 4, 30 )

Median Hourly (Snapshot) =
CALCULATE (
    MEDIAN ( fact_headcount_monthly[hourly_rate] ),
    fact_headcount_monthly[headcount_flag] = TRUE (),
    fact_headcount_monthly[month_end_date] = [Pay Snapshot Date]
)

Median Hourly Male   = CALCULATE ( [Median Hourly (Snapshot)], dim_employee[gender] = "Male" )
Median Hourly Female = CALCULATE ( [Median Hourly (Snapshot)], dim_employee[gender] = "Female" )

Median Gender Pay Gap % =
DIVIDE ( [Median Hourly Male] - [Median Hourly Female], [Median Hourly Male] )
```
Base-pay median gap at the 30 Apr 2026 snapshot. **Not** the statutory figure (no premiums or bonus). *Expected: 6.3%.* Put `dim_grade[grade_code]` on rows for the within-grade gap.

```dax
% Women (Snapshot) =
DIVIDE (
    CALCULATE ( [Month End Headcount Rows], dim_employee[gender] = "Female",
                fact_headcount_monthly[month_end_date] = [Pay Snapshot Date] ),
    CALCULATE ( [Month End Headcount Rows], fact_headcount_monthly[month_end_date] = [Pay Snapshot Date] )
)
```
Gender mix by grade, site type or shift. *Expected G1: 64.6%.*

```dax
Mean Gender Pay Gap % =
VAR _m = CALCULATE ( AVERAGE ( fact_headcount_monthly[hourly_rate] ), dim_employee[gender] = "Male",
                     fact_headcount_monthly[headcount_flag] = TRUE (), fact_headcount_monthly[month_end_date] = [Pay Snapshot Date] )
VAR _f = CALCULATE ( AVERAGE ( fact_headcount_monthly[hourly_rate] ), dim_employee[gender] = "Female",
                     fact_headcount_monthly[headcount_flag] = TRUE (), fact_headcount_monthly[month_end_date] = [Pay Snapshot Date] )
RETURN DIVIDE ( _m - _f, _m )
```
*Expected: 4.3%.*

## 9 · Formatting helpers  [Format]

```dax
Delta Arrow (lower is better) =
VAR _d = [Vol Turnover Change pp]
RETURN
    SWITCH ( TRUE (), _d < 0, "▼ ", _d > 0, "▲ ", "● " ) & FORMAT ( ABS ( _d ), "0.0" ) & " pp"

Delta Colour (lower is better) =
VAR _d = [Vol Turnover Change pp]
RETURN SWITCH ( TRUE (), _d < -0.5, "#1F7A8C", _d > 0.5, "#B8452F", "#8C6510" )
```
Use **Delta Colour** with *Conditional formatting → Field value* on the card's callout or subtitle. The arrow keeps the meaning readable without colour.

```dax
Footer Text = "Synthetic data, DataDNA December 2026 challenge."
```

## 10 · Hierarchy (optional calculated columns on `dim_employee`)

```dax
Mgmt Path   = PATH ( dim_employee[employee_id], dim_employee[manager_employee_id] )
Mgmt Depth  = PATHLENGTH ( dim_employee[Mgmt Path] )
Level 2 Mgr = PATHITEM ( dim_employee[Mgmt Path], 2, INTEGER )
```
Management chain to the Chief Executive, for a later manager-level turnover view.
