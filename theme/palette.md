# Palette: "Weald & Mere"

**Why it fits:** *Wealdmere* joins two old English landscape words, *weald* (wooded country) and *mere* (a lake). The palette takes the lake blue and woodland green from the name, then adds the warm terracotta and heather of a home-and-living retailer's showroom. It feels calm and human, which suits a people report, and it avoids the corporate black and red that make HR numbers read as alarming.

No black or near-black anywhere. The darkest colour is the text charcoal `#4A4A4A`, at the limit the brief allows.

## Swatches

| Swatch | Name | Hex | Role | Where it is used |
|---|---|---|---|---|
| ![](https://placehold.co/28x28/2B78A8/2B78A8.png) | Mere Blue | `#2B78A8` | **Primary** / series 1 | Stores (the reset group), main KPI series, links, table accent |
| ![](https://placehold.co/28x28/D2742F/D2742F.png) | Kiln Terracotta | `#D2742F` | **Secondary** / series 2 | Comparator (DC + CC), "above company rate" highlights |
| ![](https://placehold.co/28x28/9C5FA6/9C5FA6.png) | Heather Plum | `#9C5FA6` | **Accent** / series 3 | Head Office, age-band and gender-mix charts |
| ![](https://placehold.co/28x28/4E9A6E/4E9A6E.png) | Weald Green | `#4E9A6E` | Series 4 | Survey waves, pay quartiles |
| ![](https://placehold.co/28x28/F7F5F0/F7F5F0.png) | Linen | `#F7F5F0` | **Background** | Report page / canvas |
| ![](https://placehold.co/28x28/FFFFFF/FFFFFF.png) | White | `#FFFFFF` | Surface | Visual and card backgrounds |
| ![](https://placehold.co/28x28/4A4A4A/4A4A4A.png) | Charcoal | `#4A4A4A` | Text | Titles, values, labels |
| ![](https://placehold.co/28x28/5F6B72/5F6B72.png) | Slate | `#5F6B72` | Secondary text | Axis labels, captions |
| ![](https://placehold.co/28x28/9AA5AB/9AA5AB.png) | Mist | `#9AA5AB` | Muted (non-text only) | "Before" bars, baselines, footers on charts |
| ![](https://placehold.co/28x28/1F7A8C/1F7A8C.png) | Good (teal) | `#1F7A8C` | **Good** sentiment | Favourable KPI change (with ▲/▼ icon and label) |
| ![](https://placehold.co/28x28/8C6510/8C6510.png) | Warning (ochre) | `#8C6510` | **Warning** sentiment | Watch items (e.g. small samples) |
| ![](https://placehold.co/28x28/B8452F/B8452F.png) | Bad (brick) | `#B8452F` | **Bad** sentiment | Unfavourable KPI change |

## Accessibility checks (computed, not eyeballed)

**Categorical order** `#2B78A8 → #D2742F → #9C5FA6 → #4E9A6E`, checked with a colour-vision-deficiency validator (OKLab ΔE, protan/deutan/tritan simulation) on both surfaces:

| Check | Result |
|---|---|
| Lightness band (L 0.43–0.78) | PASS (all 4) |
| Chroma floor (≥ 0.10, no greyish series) | PASS |
| CVD separation, adjacent pairs | PASS, worst pair green↔plum ΔE 11.6 (deutan), target ≥ 8 |
| Normal-vision separation | PASS, worst pair ΔE 20.5, floor 15 |
| Graphic contrast vs surface (≥ 3:1) | PASS (all 4 on `#FFFFFF` and `#F7F5F0`) |

**WCAG text contrast** (AA needs 4.5:1 for normal text):

| Text colour | on White `#FFFFFF` | on Linen `#F7F5F0` |
|---|---|---|
| Charcoal `#4A4A4A` | 8.86 ✅ AAA | 8.13 ✅ AAA |
| Slate `#5F6B72` | 5.48 ✅ | 5.03 ✅ |
| Mere Blue `#2B78A8` | 4.82 ✅ | 4.43 (large text only) |
| Good `#1F7A8C` | 4.98 ✅ | 4.57 ✅ |
| Warning `#8C6510` | 5.27 ✅ | 4.84 ✅ |
| Bad `#B8452F` | 5.34 ✅ | 4.90 ✅ |

Rules that follow from the checks:
- Body text is always Charcoal or Slate. Series colours mark identity (bars, lines, dots), never the text itself.
- Terracotta, green and Mist are for marks only (they pass 3:1 for graphics, not 4.5:1 for text).
- Status colours always come with an icon (▲ ▼ ●) and a word, so meaning never depends on colour alone.
- Good/bad use a teal–brick (blue–orange axis) pair, which stays distinct for red-green colour blindness.

## Files
- `theme/powerbi_theme.json`: import in Power BI Desktop via **View → Themes → Browse for themes**.
- The same hex values are used in the notebooks (`PAL` in the first cell) and in `dashboard/dashboard_mock.html`.
