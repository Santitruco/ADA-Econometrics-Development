# Income results — David Ndungu

These aggregate tables and chart previews come from the tested [R income script](../../David_Income_Analysis.R). See [run instructions and methods](../../Income_README.md) and [preliminary findings](../../Income_Findings.md).

No person-level IPUMS data are stored here. Dollar amounts use 2008 CPI-U prices. Disability comparisons cover survey years 1988–2008 (earnings years 1987–2007). The main break model omits earnings year 1991 and has only four pre-period years. Results are preliminary associations, not causal ADA estimates.

## Charts

These SVG previews were exported from the same R plotting code. Running the main script creates PNG versions locally.

### Mean annual earnings

![Mean annual earnings by work-disability status](01_mean_earnings.svg)

### Earnings at fixed age and sex composition

![Age and sex standardized earnings](02_standardized_earnings.svg)

### Positive earnings

![Percentage of adults with positive net earnings](03_positive_earnings.svg)

### Earnings gap and fitted break

![Standardized earnings gap and fitted segmented trend](04_gap_structural_break.svg)

## Main tables

- [Annual weighted income summaries](income_by_year_disability.csv)
- [Annual disability income gaps](annual_disability_income_gaps.csv)
- [Pre/post descriptive summaries](pre_post_descriptive_summary.csv)
- [Structural-break coefficients](structural_break_coefficients.csv)
- [Joint break tests](joint_break_tests.csv)
- [Data audit by survey year](data_audit_by_year.csv)

The remaining CSV and text files document standardization, inflation adjustments, sample counts and the R session used for the run.
