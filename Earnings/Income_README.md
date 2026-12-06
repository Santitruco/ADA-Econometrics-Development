# Income analysis — David Ndungu

This part of the project asks whether the earnings gap between people with and without a work-limiting disability changed around 1992. I use IPUMS CPS ASEC data and compare civilian adults aged 25–64. The work here covers income; the group's education and health analyses are separate.

## Running the R script

Open `ADA-Econometrics-Development.Rproj` in RStudio. Keep `David_Income_Analysis.R` and `davidcodebook.xml` in the project folder. Put the downloaded `cps_00001.dat.gz` in a local folder called `data/raw/`. The uncompressed `.dat` file also works. Each member should obtain the data through IPUMS; do not upload the microdata to this public repository.

Run these commands in the R console:

```r
install.packages(c("ipumsr", "dplyr", "ggplot2", "sandwich")) # once
source("David_Income_Analysis.R")
```

If you keep the data elsewhere, set its location before running the script:

```r
Sys.setenv(ADA_CPS_DATA = "C:/your-folder/cps_00001.dat.gz")
Sys.setenv(ADA_CPS_DDI = "C:/your-folder/davidcodebook.xml")
source("David_Income_Analysis.R")
```

Replace these example paths with the locations on your own computer. The script saves two figures and one results table in `outputs/income/`. It does not save individual records, session information or run notes.

## Data and method

Annual earnings are the sum of wages, non-farm business income and farm income: `INCWAGE + INCBUS + INCFARM`. I remove the special codes for missing or inapplicable income, but keep genuine zeros and business losses. Both disability groups include people who are not employed. I use the person weight `ASECWT` and convert earnings to 2008 dollars with the BLS annual CPI-U series [1, 2]. The R script includes the CPI values, so they do not need to be downloaded each time.

The extract contains survey years 1986–2008. However, `DISABWRK` starts in 1988, and annual income refers to the previous calendar year. The disability comparison therefore covers surveys from 1988–2008 and earnings from 1987–2007. We cannot classify work disability in the 1986–1987 surveys with this variable. Earnings earned in 2008 would require the 2009 ASEC. No missing disability values are treated as “no disability.”

To make the groups more comparable, I calculate average earnings within five-year age bands and sex categories, then give every year and group the combined 1988 age and sex composition. This prevents changes in those characteristics from explaining the earnings gap by themselves. It does not make the groups identical in every other respect.

I calculate the gap as average earnings with a work-limiting disability minus average earnings without one. I then fit a structural-break model that allows the gap's level and trend to change in 1992. Income year 1991 is left out of the model. A second version also leaves out 1992, which was a partial implementation year. The time variable is centred on 1992 in both versions.

The model uses Newey–West standard errors with lag 1 to allow correlation between observations in the annual series. The confidence intervals and p-values are approximate. There are only four pre-period years, and the omitted year leaves a gap in the time series. The extract also lacks the information needed for full CPS survey-design standard errors. These limits should remain in the report.

## Files to use

| File | Purpose |
|---|---|
| `David_Income_Analysis.R` | Read and clean the data, estimate the model and make the figures |
| `Income_Findings.md` | Short methods, results and discussion for the income section |
| `outputs/income/figure_1_earnings.svg` | Figure 1: adjusted earnings for both groups |
| `outputs/income/figure_2_earnings_gap.svg` | Figure 2: the earnings gap and fitted trends |
| `outputs/income/income_results.csv` | Table 1: model estimates and the joint break tests |

The SVG files are small vector figures suitable for viewing on GitHub and placing in the report or slides.

## Sources

[1] IPUMS. (2026). *IPUMS CPS, Version 14.0* [Data set]. University of Minnesota. https://doi.org/10.18128/D030.V14.0. Extract created 1 December 2026; see `davidcodebook.xml`. Variable definitions: [earnings](https://cps.ipums.org/cps-action/variables/INCWAGE), [business income](https://cps.ipums.org/cps-action/variables/INCBUS), [farm income](https://cps.ipums.org/cps-action/variables/INCFARM), [work disability](https://cps.ipums.org/cps-action/variables/DISABWRK) and [person weights](https://cps.ipums.org/cps-action/variables/ASECWT).

[2] U.S. Bureau of Labor Statistics. (2024). *Historical Consumer Price Index for All Urban Consumers: U.S. city average, all items*. Annual averages, page 4. https://www.bls.gov/cpi/tables/supplemental-files/historical-cpi-u-202402.pdf. This table reports values to one decimal through 2006 and three decimals from 2007.
