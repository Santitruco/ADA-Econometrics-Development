# Income analysis — David Ndungu

This is the income portion of the group's ADA project. It uses repeated cross-sections of IPUMS CPS ASEC data to compare annual earnings among civilian adults aged 25–64 with and without a work-limiting disability. It does not change the group's education or health scripts.

## Run in RStudio

1. Open `ADA-Econometrics-Development.Rproj`.
2. Put `David_Income_Analysis.R` in the project root, alongside the existing `davidcodebook.xml`.
3. Create a local `data/raw/` folder and put `cps_00001.dat.gz` there. The uncompressed `.dat` file also works. Do not upload either to GitHub.
4. In the R console, run:

```r
install.packages(c("ipumsr", "sandwich")) # only needed once
source("David_Income_Analysis.R")
```

The script also recognises the original codebook name `cps_00001.xml`. Renaming an XML codebook does not change its internal data-file reference; the script passes the data path explicitly.

If the files are elsewhere, set their locations before running:

```r
Sys.setenv(
  ADA_CPS_DDI = "C:/your-folder/davidcodebook.xml",
  ADA_CPS_DATA = "C:/your-folder/cps_00001.dat.gz"
)
source("David_Income_Analysis.R")
```

Paths above are examples to replace with your own. No personal absolute paths are built into the script. All analysis, tables and plots are produced in R. A run may take a few minutes because the original file contains approximately 3.9 million records.

## Measures and sample

- **Main outcome:** annual earnings = `INCWAGE + INCBUS + INCFARM`.
- **Other outcomes:** wage/salary income, total personal income, weighted median earnings, mean earnings among positive earners, and the percentage with positive earnings.
- **Price adjustment:** annual CPI-U, US city average, all items; amounts are converted to 2008 dollars. The BLS historical annual-average series is embedded, so a run does not depend on a live inflation-data download. The source reports values to one decimal through 2006 and three decimals thereafter.
- **Population:** civilians aged 25–64 at interview, positive `ASECWT`, valid sex and employment-status codes. Unemployed people and people outside the labour force remain included.
- **Disability:** `DISABWRK = 2` versus `DISABWRK = 1`. Code 0 and missing values are not classified as non-disabled. This measures work limitation, not all disabilities or legal ADA eligibility.
- **Missing values:** NIU/missing monetary codes are removed. Genuine zeros and negative business/farm earnings are retained. A missing earnings component is not silently replaced by zero.
- **Weights:** use `ASECWT`; the IPUMS reader applies the codebook's decimal scaling.
- **Composition adjustment:** hold five-year age-band/sex composition fixed at the combined 1988 population (16 cells). This is direct standardization, not tracking the same people over time.

## The dates need careful interpretation

| Item | Available period |
|---|---|
| Downloaded survey years | 1986–2008 |
| Earnings reference years | 1985–2007 |
| Survey years with usable work-disability comparisons | 1988–2008 |
| Earnings years for those comparisons | 1987–2007 |
| Main model's pre period | 1987–1990 earnings |
| Main model's omitted transition | 1991 earnings |
| Main model's post period | 1992–2007 earnings |

ASEC annual income concerns the **previous calendar year**. The model therefore uses `income_year = YEAR - 1`, not survey year, for the break and inflation adjustment. A sensitivity model also omits 1992 because it is a partial implementation year. Both models retain the break's time origin at 1992.

The 1986–1987 survey observations are retained in the overall income summaries but cannot be used to classify work disability. No missing disability values are imputed. To include earnings earned in calendar 2008, obtain the 2009 ASEC with matching variables; the current script deliberately does not pretend that 2008 survey income was earned in 2008.

Disability, age and sex are measured at interview, after the income reference year. They are not retrospective measures of the respondent's characteristics throughout the earnings year.

## Structural-break model

First estimate the weighted annual earnings mean for each disability group. Standardize age/sex composition, then calculate:

`gap = mean earnings with work disability - mean earnings without work disability`.

A negative value means lower earnings in the work-disability group. The main regression is:

```text
gap = intercept + b1*time + b2*post + b3*time*post + error
```

Here `time = income_year - 1992`, and `post = 1` from earnings year 1992. This is a comparative interrupted time series in the group gap; it tests whether the gap's level or trend changes around the specified date. Unlike a raw before/after comparison, it allows different pre/post trends.

- `post`: fitted level change in the gap at the break, measured in 2008 dollars.
- `t:post`: change in the annual trend of the gap, measured in 2008 dollars per year.
- A negative break term implies a widening disadvantage at that point; a positive one implies a narrowing gap, holding the fitted trend structure fixed.
- The joint test asks whether both break terms are zero. It is a HAC-robust Wald/F approximation rather than the classical homoskedastic Chow test.
- Additional models examine the unadjusted earnings gap, standardized wages, standardized total income, and the full-year sensitivity.

Do not select a new break date simply because the planned test is insignificant. An exploratory unknown-break analysis would need to be labelled separately and account for searching across dates.

## Outputs

The script creates `outputs/income/` containing:

| Output | Purpose |
|---|---|
| `sample_flow.csv`, `data_audit_by_year.csv` | Record counts, exclusions and missing/zero/negative earnings |
| `overall_income_by_year.csv` | Overall income summaries, including 1986–1987 surveys |
| `income_by_year_disability.csv` | Weighted summaries by year and disability group |
| `age_sex_standardized_income.csv` | Means at fixed age/sex composition |
| `annual_disability_income_gaps.csv` | Annual earnings, wage and total-income gaps |
| `pre_post_descriptive_summary.csv` | Equal-year averages within each period and group |
| `structural_break_coefficients.csv` | Coefficients, approximate HAC standard errors and intervals |
| `joint_break_tests.csv` | Joint level-and-trend break tests |
| `main_model_fitted_gaps.csv` | Observed gaps and fitted main-model values |
| Four numbered PNG figures | Raw/standardized earnings, positive earnings and fitted gap |
| `cpi_u_reference.csv`, `run_notes.txt`, `session_info.txt` | Sources, choices and reproducibility information |

Only aggregate tables and figures are exported. The script never saves cleaned person-level records. The group's existing `.gitignore` protects local data files.

## Interpretation limits for the report

There are only four pre-period annual observations in the main model. Standard errors use Newey–West HAC with lag 1 on the observed annual series and approximate t/F reference distributions. They are exploratory and do not reproduce full CPS survey-design uncertainty; full design or replicate-weight information is not present in the extract. Omitting a year also means adjacent observations across that omission are not one calendar year apart.

A break cannot by itself prove an ADA effect. Consider the early-1990s recession, CPS questionnaire/methodology changes, income topcoding, changing composition of the work-disability group and the mismatch between interview disability and prior-year income. Disability identification is itself tied to work capacity. The main model adjusts age and sex, not every possible confounder. It omits employment and education controls because these may be pathways affecting earnings; the 1992 education redesign is another reason not to insert education mechanically.

Earnings across all eligible adults capture both participation and earnings conditional on working. This is not an hourly-wage analysis and is not a household living-standard index. `INCTOT` includes non-earnings income and is reported separately. No composite HDI is calculated.

## Sources

- IPUMS CPS extract metadata: `davidcodebook.xml` / original `cps_00001.xml`, extracted 1 December 2026. DOI and version are recorded in that file; use the matching IPUMS-generated citation.
- [INCWAGE](https://cps.ipums.org/cps-action/variables/INCWAGE), [INCBUS](https://cps.ipums.org/cps-action/variables/INCBUS), [INCFARM](https://cps.ipums.org/cps-action/variables/INCFARM), [INCTOT](https://cps.ipums.org/cps-action/variables/INCTOT).
- [DISABWRK](https://cps.ipums.org/cps-action/variables/DISABWRK) and [ASECWT](https://cps.ipums.org/cps-action/variables/ASECWT).
- [BLS historical annual CPI-U table](https://www.bls.gov/cpi/tables/supplemental-files/historical-cpi-u-202402.pdf), annual averages on page 4.
