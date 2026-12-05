# Interview prep: Wealdmere People Analytics

Five STAR answers you can give about this project, plus a portfolio blurb. Numbers are from `docs/metrics.json` (synthetic data: say so if asked).

---

## 1 · Cleaning challenge: "There was no leaver flag"

**Situation.** The HR extract had a monthly headcount snapshot (94,223 rows) and an employee table, but deliberately no leaver flag, and turnover was the central KPI for every question.

**Task.** Build a turnover measure that is correct, reproducible in Python, SQL and DAX, and puts each leaver in the site and age band they actually left from.

**Action.** I defined a *leaving row* as the colleague's snapshot in the month containing their `termination_date`, flagged it in Python, and asserted that every one of the 2,691 leavers had exactly one leaving row. The audit found 84 colleagues who left on the last day of a month, so they also count in that month's headcount. I kept that, because it matches the brief's definition, and documented it. I also caught the byte-order mark on every file header and two label columns that Power BI would silently turn into dates.

**Result.** One definition (annualised voluntary turnover = leavers ÷ month-end headcount × 12) gives **29.1%** company-wide in Python, SQL and DAX. The SQL smoke test in notebook 05 checks the numbers match automatically. All 100% of rows were kept, and every step is in `cleaning_log.md`.

## 2 · Key insight: "The reset worked, and for the reasons it targeted"

**Situation.** The People Director wanted to know whether the April 2025 Store Rota and Pay Reset worked before deciding whether to extend it.

**Task.** Separate the effect of the reset from everything else that changed between 2024 and 2026.

**Action.** A plain before/after on stores would have mixed the reset up with the labour market. So I used a **difference-in-differences** design with the distribution centres and contact centre as the comparator (they didn't get the reset), excluded the transition quarter, and fitted a Poisson model on site-month counts with site-clustered errors. Then I checked the *mechanism*: leaving reasons, and the survey items on rota and pay.

**Result.** Store turnover fell from **41.8% to 24.4%**, while the comparator barely moved (27.3% → 25.9%). That is a **−15.9 pp** difference-in-differences (rate ratio 0.62, 95% CI 0.52–0.73). Pay-driven exits fell from 11.6% to 3.3% a year, and store eNPS rose 18.5 points. The recommendation was to keep it and pilot it at the contact centre, which now has the highest turnover (33.6%). It also showed the *next* problem: career progression became the #1 reason for leaving (30%).

## 3 · Technical decision: "Median, cohorts and the right denominator"

**Situation.** Several of the brief's questions could easily be answered wrongly: time to fill is skewed, recent hires haven't had time to leave, and absence has two unrelated shift columns.

**Task.** Pick measures that would survive a sceptical HR director or finance partner.

**Action.** I used the **median** for time to fill (skew 3.1; mean 22.9 vs median 21 days). For first-year resignation I built a **fair cohort**: only hires up to 30 Sep 2025, so every hire had a full year in which to leave. For absence by shift I filtered each fact by its own `shift` column, because the two aren't related. I wrote the SQL medians with `ROW_NUMBER()` and the "middle row" trick so they work in both MySQL and SQLite.

**Result.** Without the cohort, recent channels would have looked artificially "sticky". With it, the comparison is clean: Employee Referral **20.7%** vs Job Board **53.7%** first-year resignation (χ² p < 0.001). That became the main hiring recommendation.

## 4 · Model / stats choice: "Simple beat complex"

**Situation.** 52% of voluntary leavers go in their first year, so the People team wanted to know which new starters need the most support.

**Task.** Build a first-year resignation risk model using only what is known on day one, and be honest about how good it is.

**Action.** 1,920 hires, 44% positive. I compared two baselines (base rate; recruitment source only) with a regularised logistic regression and gradient boosting, using a stratified hold-out set and 5-fold CV. I reported ROC-AUC, PR-AUC, Brier score and top-quintile capture, checked calibration, and used permutation importance plus odds ratios to explain it. I deliberately left out gender, and I flagged that age must not be used for any hiring decision.

**Result.** The **logistic regression won** (test AUC 0.65 vs 0.63 for boosting and 0.58 for the source-only baseline). It is also the easier one to explain. AUC 0.65 is modest, but the highest-risk fifth of hires resigned at **64%** vs **23%** for the lowest (**2.8×**), which is good enough to target onboarding check-ins. Recruitment source was the top driver (Referral odds 0.33×), which backed up the descriptive finding.

## 5 · Impact: "Turning the pay gap from a fairness worry into a plan"

**Situation.** The median gender pay gap in base pay was **6.3%**, and the People Director needed to know whether it meant unequal pay or a structural problem, because the fix is completely different.

**Task.** Find out how much of the gap is pay for the same work and how much is *who works where*.

**Action.** I fixed one snapshot (30 Apr 2026), compared medians within each grade, ran OLS on log pay with and without grade fixed effects, and looked at gender mix by grade, site type, shift and pay quartile. I was explicit that this is base pay, not the statutory figure.

**Result.** The within-grade gap is about zero (adjusted −0.09%, p = 0.30), and grade explains **98%** of the gap. Women are 65% of the lowest grade, and DCs (better-paid G2 and night shift) are only 19% female. So the recommendation was progression out of G1 and recruiting women into DC roles, not within-grade pay corrections, with one grade (G4, +3.8%) flagged for review. That changed the conversation from "are we paying women less?" to "where are women in our structure?".

---

## Portfolio blurb (LinkedIn / CV, ~120 words)

**Wealdmere People Analytics: did a retail pay & rota reset work?** End-to-end people-analytics project on a 33-month HR dataset (94k monthly snapshots, 5.5k colleagues; DataDNA Dec 2026 challenge, synthetic). I audited and cleaned 9 tables in Python, built a MySQL star schema with 13 analysis queries (CTEs, window functions), and designed a 3-page Power BI report with DAX measures and a custom theme. A difference-in-differences model showed the store reset cut voluntary turnover from 41.8% to 24.4% (−15.9 pp vs control sites). Half of all leavers go in year 1, and referral hires resign 2.6× less than job-board hires. The 6.3% gender pay gap is structural (≈0% within grade). A logistic-regression risk model flags new starters who resign at 2.8× the rate of the lowest-risk group. **Tools:** Python, pandas, statsmodels, scikit-learn, SQL, Power BI, DAX, Power Query.

## Quick-fire questions to rehearse

- *Why not just compare stores before and after?* Because the whole company could have changed. The comparator removes that; its own change was only −1.5 pp and not significant.
- *What's the weakest part of your analysis?* Only three non-store sites form the comparator, and store turnover was already easing just before rollout. I'd strengthen it by running the contact-centre pilot as a planned experiment.
- *Why is AUC 0.65 acceptable?* The use is ranking for support, not deciding about individuals. The top fifth is 2.8× the bottom fifth and the model is well calibrated.
- *How did you make sure Python, SQL and Power BI agree?* Notebook 05 loads the same CSVs into SQLite, runs every SQL query, and asserts the headline numbers match `metrics.json`. The DAX guide lists the expected values.
