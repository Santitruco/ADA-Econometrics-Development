# Development Synthesis: the Disability Development Index

Santiago Del Moral · ADA econometrics project · due 9 December 2026

`Santi_Development_Synthesis.R` combines the team's three dimensions into one index. It builds a Human Development Index (HDI) for disabled and for non-disabled adults aged 25 to 64, then takes the ratio, disabled / non-disabled, the way UNDP builds the Gender Development Index. That ratio is the Disability Development Index (DDI). An exact log decomposition shows how much each dimension moves the DDI between the years before Title I took effect (1988 to 1990) and the years after (1992 to 2007).

| Dimension | Source | Definition reused from |
| --- | --- | --- |
| Earnings | CPS ASEC | David: INCWAGE + INCBUS + INCFARM in 2008 dollars, DISABWRK, his sample filters |
| High school completion | CPS ASEC | Thonyta: flags harmonized across the 1992 EDUC recode |
| 10-year survival | NHIS linked mortality | Zack: LATOTAL / LANY disability, mortality from MORTDODY |

None of the teammates' scripts are changed.

## How to run

```r
install.packages(c("dplyr", "tidyr", "ggplot2", "ipumsr","sandwich"))
```

From the repo root:

```bash
Rscript development_synthesis/Santi_Development_Synthesis.R
```

The script picks its mode by itself:

| Mode | When it runs | Reads | Writes to `development_synthesis/output/` |
| --- | --- | --- | --- |
| From microdata | Both `.dat` files are found | CPS and NHIS microdata | The annual series, both tables, both figures, and a validation printout |
| From the saved series | Either `.dat` file is missing | `output/ddi_series.csv` | Both tables and both figures |

Both modes give byte-identical tables and figures, so teammates without the microdata can reproduce every result. ipumsr is needed only for the microdata mode.

The default data paths are one level above the repo: `../Earnings and Educ/cps_00001.dat` (codebook `cps_00001.xml` beside it) and `../Health Data/ADA_health.dat` (codebook `healthcodebook.xml` in this repo). To use other paths, set them before running, as in David's script:

```r
Sys.setenv(ADA_CPS_DATA = "path/to/cps_00001.dat", ADA_CPS_DDI = "path/to/cps_00001.xml",
           ADA_NHIS_DATA = "path/to/ADA_health.dat", ADA_NHIS_DDI = "healthcodebook.xml")
source("development_synthesis/Santi_Development_Synthesis.R")
```

Never commit the `.dat` files; `.gitignore` already blocks them. `ddi_series.csv` holds only weighted group averages and counts, so it is safe to commit. The smallest group behind the three main series is 4,016 people (disabled adults in one NHIS year). Thonyta's ages 25 to 34 series, used in one Table 2 row, go down to 686, the same counts her own `outputs/T_education/education_series.csv` already publishes.

## Design

| Choice | Value |
| --- | --- |
| Population | Ages 25 to 64 for all three dimensions |
| Rows | Calendar years 1988 to 2007. Earnings in row Y come from survey Y+1, because CPS earnings refer to the year before the interview (David's income-year timing). Education and health come from survey Y. |
| Periods | Pre 1988 to 1990, post 1992 to 2007. 1991, the transition year, is left out of the period means. |
| Standardization | Every level uses the combined 1988 mix of 8 five-year age bands by sex, separately in CPS and NHIS |
| Income index | Mean earnings including zeros and losses, converted to 2017 dollars (CPI-U 245.120 / 215.303), natural log, goalposts $100 and $75,000 |
| Education index | Share with at least a high school diploma, goalposts 0 and 1 |
| Health index | 10-year survival, goalposts 0 and 1 (0 is a natural zero, as 20 years is for life expectancy in the HDI) |
| Aggregation | Geometric mean of the three indices; DDI = HDI disabled / HDI non-disabled |
| Decomposition | ln DDI = 1/3 × sum over dimensions of ln(index disabled / index non-disabled), exact |

## Outputs in `development_synthesis/output/`

| File | Contents |
| --- | --- |
| `ddi_series.csv` | One row per calendar year 1987 to 2008: levels by group (`_0` non-disabled, `_1` disabled) and counts (`n_*`). `hsy` and `bay` are Thonyta's ages 25 to 34 series. |
| `table_1_indices.csv` | Levels, indices and HDI by group and period, the disabled / non-disabled ratios (the composite ratio is the DDI), and each dimension's contribution to the change in ln DDI |
| `table_2_sensitivity.csv` | The DDI pre and post, and the change in ln DDI, under six choices: the main design; education as the mean of the HS and BA indices; HS share for ages 25 to 34 (Thonyta's population); health goalposts 0.80 to 1.00; arithmetic instead of geometric mean; survey-year instead of calendar-year rows |
| `figure_1_ddi.svg` | The annual DDI, with the pre and post DDI from Table 1 as dashed lines. The subtitle gives the decomposition, so the DDI is never shown alone. |
| `figure_2_decomposition.svg` | Each dimension's contribution to ln DDI relative to 1988, with the total as points |

## Reading the tables

- **Goalposts set the weights.** With health goalposts of 0.80 to 1.00 instead of 0 to 1, the health index spreads out and survival dominates the change in the DDI. Show the Table 2 row next to any DDI result (Ravallion 2012).
- **Two surveys.** CPS `DISABWRK` is a work limitation and NHIS `LATOTAL` / `LANY` is any activity limitation. The DDI compares group averages from different people, not the same people. UNDP notes that capturing overlapping inequalities needs all data from one survey (Technical Note 2, p. 7).
- **A short pre period.** Pre means rest on three years. Pre starts in 1988 here because education and health start then, so the pre earnings means differ slightly from David's, whose pre period includes 1987 ($34,569 here against his $34,534 for non-disabled adults).
- **The decomposition is exact only for the geometric mean.** The arithmetic-mean row of Table 2 reports the DDI only.
- **BA and the 1992 recode.** The CPS changed how it codes education in 1992. Thonyta's flags bridge the change, but read the HS and BA row of Table 2 with it in mind.

## Validation

A run from the microdata rebuilds the inputs and prints the differences from the teammates' published numbers:

- **David:** 1,822,116 person-year records, exact; period means within $0.50 of `Income_Findings.md`.
- **Thonyta:** HS and BA series within 1e-13 of `outputs/T_education/education_series.csv`, and identical counts.

## Sources

- UNDP (2024). [Human Development Report 2023/2024 Technical Notes](https://hdr.undp.org/sites/default/files/2023-24_HDR/hdr2023-24_technical_notes.pdf).
  - Technical Note 1: goalposts, the natural zero and the education mean, p. 3; natural log of income and geometric mean, p. 4.
  - Technical Note 2: the single-survey requirement for overlapping inequalities, p. 7.
  - Technical Note 3: the GDI as the ratio of female to male HDI, pp. 7 to 8.
- Ravallion, M. (2012). [Mashup Indices of Development](https://doi.org/10.1596/15345). *World Bank Research Observer* 27(1), 1 to 32. The abstract contrasts composite indices with the "dashboard" of separate components.
- IPUMS CPS, Version 14.0 ([doi:10.18128/D030.V14.0](https://doi.org/10.18128/D030.V14.0)) and IPUMS NHIS, Version 8.2 (codebook in this repo).
