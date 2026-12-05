# Analysis findings: Wealdmere People Analytics, Year-End Review (Jan 2024 – Sep 2026)

> Synthetic data, DataDNA December 2026 challenge. Wealdmere Group is a fictional UK retailer; do not cite these figures as evidence about any real organisation.

All numbers come from `notebooks/03_eda_analysis.ipynb` and `04_modeling.ipynb` (saved in `docs/metrics.json`). The headline figures were re-computed in SQL (`sql/03_analysis_queries.sql`) and match. Charts are in `docs/figures/`.

## Executive summary

| # | Finding | Number |
|---|---|---|
| 1 | **The reset worked.** Store voluntary turnover fell far more than at sites that did not get it. | Stores **41.8% → 24.4%** a year; comparator 27.3% → 25.9%; **difference-in-differences −15.9 pp** (rate ratio 0.62, 95% CI 0.52–0.73, p < 0.001) |
| 2 | **It worked for the reasons it targeted.** Pay and hours exits fell by about 70%; career progression is now the #1 reason stores lose people. | Pay exits 11.6% → 3.3% a year; Hours 10.6% → 3.3%; Career Progression = **30.3%** of store leavers post-reset |
| 3 | **Most people leave in their first year, and the channel they came through predicts it.** | **52.4%** of voluntary leavers went in year 1; first-year resignation **20.7%** (Employee Referral) vs **53.7%** (Job Board) |
| 4 | **Absence is a night-shift and winter problem.** | DC night shift **5.80%** vs company **2.71%**; Q1 is the worst quarter (3.33%) |
| 5 | **The gender pay gap is structural, not unequal pay for the same work.** | Median gap **6.3%**; ≈ **0%** within grade (adjusted −0.09%, p = 0.30); grade explains **98%** |

**Headline recommendation for the People Director:** keep the Store Rota and Pay Reset and pilot it at the Contact Centre, which now has the highest turnover of any site type (33.6%). Put the next pound into the **first year**: move hiring spend from Job Board and agencies to a funded referral scheme, and use the new-starter risk model to target onboarding support. Then build store career paths.

---

## Q1 · Did the Store Rota and Pay Reset work?

**Answer:** Yes. Store voluntary turnover fell by 17.4 pp (−42%) while the comparator barely moved. After allowing for the company-wide trend, the reset is associated with a **15.9 pp** fall, and the result is statistically robust.

**Evidence**
- Annualised voluntary turnover, Pre-Reset (Jan 2024–Mar 2025) vs Post-Reset (Jul 2025–Sep 2026), Transition excluded:

  | Group | Pre | Post | Change |
  |---|---|---|---|
  | **Stores (reset)** | 41.8% | 24.4% | **−17.4 pp** |
  | Comparator: DC + CC | 27.3% | 25.9% | −1.5 pp |
  | (Distribution Centres) | 23.3% | 22.9% | −0.4 pp |
  | (Contact Centre) | 37.8% | 33.6% | −4.2 pp |
  | Head Office (not a comparator) | 13.3% | 10.2% | −3.0 pp |

- Poisson regression on site-month counts for 63 sites (60 stores, 2 DCs, 1 contact centre) over the 30 Pre/Post months, exposure = month-end headcount, site-clustered errors: store × post rate ratio **0.62** (95% CI 0.52–0.73, p = 1.6 × 10⁻⁸). The comparator's own post-period change is not significant (p = 0.38). *Figure: `03_q1_turnover_trend.png`.*
- **Store by store:** turnover fell in **49 of 59** stores (83%), median −14.2 pp (Wilcoxon signed-rank p < 0.001). The effect was not uniform. The biggest falls came in stores that had very high turnover before (Preston 116% → 44%, Inverness 101% → 35%). Ten stores rose, by up to +18.9 pp (Doncaster, Kingston upon Thames). Milton Keynes is excluded because it opened inside the window. *Figure: `03_q1_store_change.png`.*
- **Leaving reasons (stores):** the reason mix changed significantly (χ² p < 0.001). Pre-reset the top reasons were **Pay (27.8%)** and **Hours & Scheduling (25.4%)**. Post-reset they were 13.4% and 13.6%, and **Career Progression rose to #1 (30.3%)**. As annualised rates, pay exits fell from 11.6% to 3.3% a year and hours exits from 10.6% to 3.3%. *Figure: `03_q1_store_reasons.png`.*
- **eNPS:** store eNPS went from **−11.3** (Oct 2024) to **+7.2** (Oct 2025), +18.5 points (bootstrap 95% CI +11.5 to +25.5), and held at +7.9 (Jun 2026). DC + CC drifted down (−4.1 → −8.6). Store survey items moved where the reset acted: *rota & hours* 2.91 → 3.84 and *fair pay* 2.89 → 3.74 out of 5. The same items at DC + CC did not move. *Figure: `03_q1_enps.png`.*
- **eNPS predicts turnover:** across 107 store-waves, store eNPS correlates with that store's voluntary turnover over the next six months (**r = −0.44**, Spearman ρ = −0.50, p < 0.001). Each +10 eNPS points goes with about 3 pp lower turnover. The link is stronger after the reset (r = −0.56) than before (r = −0.27). *Figure: `03_q1_enps_vs_turnover.png`.*

**Recommended action:** **keep** the reset in stores. **Pilot** a version for the Contact Centre (33.6% post-reset, now the highest of any site type; flat eNPS). Use store eNPS as an **early-warning indicator**: review any store whose eNPS falls below 0 within a month of the survey. Investigate the 10 stores where turnover rose (manager change, local labour market).

## Q2 · Where are we losing people?

**Answer:** In the **first year**, among **18–24-year-olds**, and through **Job Board and agency hires**.

**Evidence**
- **52.4%** of the 2,224 voluntary leavers left within 12 months of joining, and **36.6% within 6 months**. *Figure: `03_q2_tenure_at_exit.png`.*
- **First-year resignation rate by recruitment source** (cohort of 1,920 hired Jan 2024–Sep 2025, everyone with 12 months of follow-up; overall 43.7%):

  | Source | Hires | Resigned in year 1 |
  |---|---|---|
  | Employee Referral | 271 | **20.7%** |
  | Social Media | 269 | 37.2% |
  | Careers Website | 353 | 40.2% |
  | Recruitment Agency | 330 | 50.6% |
  | Job Board | 697 | **53.7%** |

  The spread is **33.0 pp (2.6×)**, χ² p < 0.001. Job Board is the largest channel *and* the worst, so it is the biggest single source of early leavers. *Figure: `03_q2_first_year_by_source.png`.*
- **Age band:** 18–24s have **54.4%** annualised voluntary turnover, +25.3 pp above the company's 29.1% and 2.8× the 45–54 band (19.4%). This holds in every site type (stores 55.6%, contact centre 70.0%, DCs 44.7%). *Figure: `03_q2_age_band.png`.*
- The reset also helped new starters. Store hires resigning in year 1: 47.6% (hired pre-reset) → 40.7% (hired post-reset, 140 hires, small sample).

**Recommended action:** set a **first-year retention target** (e.g. year-1 resignation from 44% to 35%). Fund an **employee referral scheme**. Build a structured 30/60/90-day onboarding with a buddy, especially for under-25s, and target it with the risk model (see Model results).

## Q3 · Which recruitment channels should we invest in?

**Answer:** **Employee Referral.** It has the highest offer acceptance and by far the best first-year retention, at the same speed as the other channels. Job Board is the weakest on quality. Technology roles are the slowest to fill.

**Evidence**
- **Median days to fill** (Filled + Offer Accepted; median because days are skewed, skew = 3.1): Store Operations **19**, Logistics 25, Customer Service 27, Support Functions 29, Commercial 38, **Technology 62** (Kruskal–Wallis p < 0.001). Technology and Commercial rest on 32 and 41 requisitions. *Figure: `03_q3_time_to_fill.png`.*
- **External channel scorecard:**

  | Source | Offer acceptance | Median days to fill | Year-1 resignation |
  |---|---|---|---|
  | **Employee Referral** | **91.9%** | 21 | **20.7%** |
  | Social Media | 80.4% | **19** | 37.2% |
  | Careers Website | 79.5% | 21 | 40.2% |
  | Recruitment Agency | 81.1% | 23 | 50.6% |
  | Job Board | 78.6% | 21 | 53.7% |

  Acceptance differs significantly by source (χ² p < 0.001). Applications per hire are similar everywhere (45–50), so channels differ in **who** they bring, not **how many**. *Figure: `03_q3_channel_scorecard.png`.*

**Recommended action:** **shift budget from Job Board and agency spend into referral bonuses** and the careers site. Keep Social Media for speed-critical store roles. For Technology, use specialist sourcing and a pipeline/talent pool, because a 62-day median suggests a sourcing problem rather than a process problem.

## Q4 · Sickness absence

**Answer:** Absence is highest on the **distribution-centre night shift** and in **Q1 (January–March)**. Long-term musculoskeletal and mental-health absence drives the days lost.

**Evidence** (rate = working days lost ÷ available working days, both FTE-adjusted; company **2.71%**)
- **Site type × shift:** DC Night **5.80%** (+3.09 pp vs company) · Contact Centre 3.85% (+1.14) · DC Day 2.78% (+0.07) · Store 2.34% (−0.37) · Head Office 1.17% (−1.54). Inside the DCs, night minus day = **+3.0 pp** (cluster-bootstrap 95% CI +2.35 to +3.70), so the night effect is not a site effect. *Figure: `03_q4_absence.png`.*
- **By shift:** Night 5.80% vs Day 2.41%. **By site type:** DCs 3.92%, Contact Centre 3.85%, Stores 2.34%, Head Office 1.17%.
- **Quarter of year:** **Q1 3.33%**, Q4 2.87%, Q2 2.44%, Q3 2.28%. Winter is the peak.
- **Reasons:** Musculoskeletal (27.9% of days) and Mental Health (23.9%) cause half of all days lost. Long-term spells (≥ 20 days) are only 9.6% of spells but **41.4% of days lost**.

**Recommended action:** run a **night-shift wellbeing pilot** in the DCs: manual-handling and musculoskeletal support, fatigue-aware rota design, and an occupational-health fast track for spells past 10 days. Plan **Q1 cover** in advance. Add early intervention for mental-health absence, since a small number of long spells drives most of the days lost.

## Q5 · Is the gender pay gap a fairness issue or a structure issue?

**Answer:** **Structure.** Men and women in the same grade are paid the same. The 6.3% gap exists because women are concentrated in the lowest-paid grade and in store roles, while the better-paid operative grade and night shifts are mostly male.

**Evidence** (snapshot 30 April 2026, `headcount_flag = TRUE`, 2,793 colleagues, 53% female; **base** hourly pay only, so this is *not* the statutory figure, which includes premiums and bonus)
- **Median gap 6.3%** (men £14.19, women £13.30 an hour); mean gap 4.3%.
- **Within grade:** G1 +0.1%, G2 −0.1%, G3 −0.2%, G5 +1.3%, G6 −0.1%, G7 +1.8% (n = 6). **G4 +3.8%** (n = 129) is the only grade worth a closer look.
- **Adjusted gap:** OLS of log hourly pay on gender gives −3.8% (gender only). Adding grade brings it to **−0.09% (95% CI −0.26% to +0.08%, p = 0.30)**, so grade explains **98%** of the gap. Adding site type and shift changes nothing.
- **Who works where:** women are **65% of G1** Store Colleagues (lowest pay) and 63% of store staff. G2 (operatives/advisors) is 37% female; **DCs are 19% female** and the night shift is 18% female. By pay quartile, women are 67% of the lowest quarter and 37–47% of the upper two. *Figure: `03_q5_pay_gap.png`.*

**Recommended action:** report it as a **structural gap**. Within-grade pay corrections would not close it. What would close it: (1) **progression of women out of G1** into supervisor and G3+ roles (links to the store career-path priority), (2) **attracting women into DC operative roles**, and (3) a check of the G4 gap (+3.8%). Publish the within-grade analysis alongside the statutory figure.

## Q6 · What the 2027 people plan should prioritise

| Priority | Why (measured) | First action | KPI to track |
|---|---|---|---|
| **1. Keep the reset; pilot it at the Contact Centre** | Stores −17.4 pp, DiD −15.9 pp; CC now 33.6%, highest of any site type | 6-month CC rota-and-hours pilot with a DC control | CC voluntary turnover, CC eNPS |
| **2. Fix the first year** | 52.4% of voluntary leavers go in year 1; Referral 20.7% vs Job Board 53.7% | Referral scheme; 30/60/90 onboarding targeted by risk tier | Cohort year-1 resignation (target 35%) |
| **3. Store career paths** | Career Progression now 30.3% of store leavers (#1); also the lever for the pay gap | Store supervisor development programme, internal-first posting | Internal fill %, store career-progression exits |
| **4. DC night-shift and winter absence** | Night 5.80% vs 2.71%; Q1 3.33%; long-term = 41% of days | Night-shift wellbeing pilot, OH fast track | Night absence rate, long-term days lost |
| **5. Explain the pay gap as structure** | 6.3% median, ≈ 0% within grade, 98% explained by grade | Gender pay narrative + progression targets for G1 → G2/G3 | % women in G3+ |

---

## Statistical tests used (plain English)

| Test | Used for | What it told us |
|---|---|---|
| **Poisson regression with exposure offset, site-clustered SEs** | Reset difference-in-differences | The store fall is about 38% beyond what the comparator trend predicts, very unlikely to be chance (p < 0.001) |
| **Wilcoxon signed-rank** | Same stores before vs after | Most stores improved, not just a few large ones (p < 0.001) |
| **χ² test of independence** | Leaving-reason mix; first-year resignation by source; offer acceptance by source | All three really do differ between groups (p < 0.001) |
| **Bootstrap confidence interval** | Change in store eNPS; DC night vs day absence (resampling people) | Store eNPS rose 11.5 to 25.5 points; night shift is 2.35 to 3.70 pp higher |
| **Pearson / Spearman correlation** | Store eNPS vs next-6-month turnover | A moderate negative link (r ≈ −0.44 to −0.50) that holds in both linear and rank form |
| **Kruskal–Wallis** | Time to fill across job families | Skewed waiting times differ by family (p < 0.001) |
| **OLS on log pay, robust (HC3) SEs** | Adjusted gender pay gap | Once grade is held constant there is no detectable gap (p = 0.30) |

## Model results (first-year resignation risk)

- **Population:** 1,920 hires (Jan 2024–Sep 2025); target = resigned voluntarily within 365 days (43.7%). Day-one features only.
- **Results on the held-out test set (n = 480):**

  | Model | CV ROC-AUC | Test ROC-AUC | PR-AUC | Brier |
  |---|---|---|---|---|
  | Baseline: base rate | 0.50 | 0.50 | 0.44 | 0.246 |
  | Baseline: source-only logistic | 0.63 | 0.58 | 0.49 | 0.242 |
  | **Logistic regression (all features)** | **0.68** | **0.65** | **0.60** | **0.231** |
  | Gradient boosting | 0.65 | 0.63 | 0.58 | 0.240 |

- **Interpretation:** recruitment source is the strongest driver (permutation importance 0.078 AUC, twice any other feature). Odds ratios: Employee Referral **0.33×** and Job Board **1.87×** vs Careers Website. Age band is second (every band over 24 has lower odds than 18–24; 45–54: 0.47×).
- **Usefulness:** the top-risk fifth of hires resigned at **64%** in year 1 vs **23%** for the lowest fifth (**2.8×**), and predicted rates track actual rates in every tier. Good enough to **target onboarding support**, not to make decisions about individuals.

## Limitations

1. **Synthetic data.** The patterns were simulated around UK benchmarks. The methods transfer; the numbers do not describe a real employer.
2. **Association, not proof of cause.** DiD assumes stores and the comparator would have followed parallel trends without the reset. Pre-period trends are broadly parallel (`03_q1_turnover_trend.png`), but store turnover was already easing in early 2025, just before rollout (possibly anticipation of the announced change), DCs and the CC are different labour markets, and only 3 non-store sites form the comparator.
3. **Small units.** Individual store rates (18–40 colleagues) are noisy. Treat store rankings as direction, not precise size. Technology/Commercial time-to-fill and G7/G8 pay rest on very small counts.
4. **Survey.** Responses are anonymous and cannot be linked to leavers. The eNPS–turnover link is at site level only. 15 site-waves were suppressed (< 10 responses). The June 2026 wave has only 3 months of follow-up.
5. **Pay.** Base pay only (no shift premium or bonus), so this is not the statutory gender pay gap. Night-shift premiums, which go mostly to men, would probably *widen* the statutory figure.
6. **Absence.** Spells are attributed to their start month. Spells still open on 30 Sep 2026 are cut off, so 2026 Q3 is understated. Bank holidays are counted as working days for everyone.
7. **Cost.** No cost data, so savings from lower turnover are not valued.

## Next steps

1. Run the **Contact Centre pilot** with the DCs as control and measure it with the same DiD design.
2. Add **cost per hire** and **cost of a leaver** to value the reset and the channel shift in pounds.
3. Link exit-interview text to leaver records to separate *career progression* into pay-band, promotion and skills reasons.
4. Re-fit the risk model each quarter as post-reset cohorts mature, and add manager-level features (team turnover, manager tenure) via the `PATH()` hierarchy.
5. Build the **statutory** gender pay gap (with premiums and bonus) for the April 2026 snapshot, and compare it with the base-pay result here.
