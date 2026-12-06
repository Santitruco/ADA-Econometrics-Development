# Education: did the disability gap in schooling change around 1992?

## Methods

For the education part of our project, I compare educational attainment among adults aged 25 to 34 with and without a work-limiting disability. I focus on this age group because most people finish their schooling by their mid-30s, so a law passed in 1990 could plausibly affect the attainment of younger cohorts but not of older adults. The data come from the IPUMS CPS ASEC [1]. I use two outcomes: the percentage of adults who completed high school, and the percentage who completed a bachelor's degree or more. I use the survey's person weights, and I measure education as of the survey year.

The comparison covers the 1988 to 2008 surveys, because the work-disability variable begins in 1988. I adjust for sex and five-year age band by giving both groups the combined 1988 composition in every year. The CPS changed how it records education in 1992, from years of schooling completed to highest degree earned. To keep the measures comparable across that change, I count anyone who finished 12th grade (diploma or unclear) as a high school completer, and anyone who finished four or more years of college as a bachelor's completer. Using only the post-1992 degree codes would have produced a large artificial jump in 1992.

For each outcome I calculate the gap as the percentage for adults with a work-limiting disability minus the percentage for adults without one. I then fit a structural-break model that allows the gap's level and trend to change in 1992, with time centered on 1992. The main model omits 1991 as a transition year, and a check also omits 1992. Standard errors are Newey-West with lag 1. They are approximate, because the model has only 20 annual observations and the extract lacks the information needed for full CPS survey-design standard errors.

## Results

Figure 1 shows that adults without a work-limiting disability completed high school at a steady rate of about 87 to 88 percent throughout the period. For adults with a work-limiting disability, the rate rose from an average of about 70 percent in 1988 to 1990 to about 74 percent in 1992 to 2008, and reached 79 percent in 2008. The high school gap therefore narrowed, from an average of about −17 percentage points before the break to about −14 points after it. The figures average the annual values equally within each period, and the periods have different lengths, so this comparison is descriptive.

![Figure 1. High school completion by work-disability status](outputs/T_education/figure_1_hs_by_group.png)

*Figure 1. Percentage of adults aged 25 to 34 with at least a high school diploma, adjusted for sex and age band. The dashed line marks 1992.*

Figure 2 shows the high school gap and the lines fitted by the main model. The model does not detect a break at 1992. The estimated immediate change in the gap is about −4.3 points and the change in its annual trend is about −0.8 points per year, but neither is statistically distinguishable from zero, and the joint test does not reject no change (Table 1). The gap was already narrowing before 1992, at about 1.3 points per year, and it continued to narrow afterward, at about 0.5 points per year.

![Figure 2. Disability gap in high school completion](outputs/T_education/figure_2_hs_gap.png)

*Figure 2. The adjusted gap in high school completion (disabled minus non-disabled) and the fitted trends before and after 1992. The model omits 1991.*

For bachelor's degrees, the gap widened over the period, from an average of about −15 points before 1992 to about −20 points after, and to −23 points by 2008. This happened because completion among adults without a disability rose from about 24 percent to 33 percent, while completion among adults with a disability stayed between about 6 and 11 percent. The model estimates a level change of about −4.3 points, with a confidence interval that only barely excludes zero, and a trend change of about −0.9 points per year that is not statistically significant (Table 1).

*Table 1. Main structural-break results (1991 omitted). Confidence intervals and p-values use approximate Newey-West inference. Gaps are in percentage points.*

| Outcome | Result | Estimate | Approximate 95% confidence interval | Approximate p-value |
|---|---|---|---|---|
| High school | Immediate change in the gap at 1992 | −4.30 | −9.98 to 1.38 | 0.128 |
| High school | Change in the annual trend of the gap | −0.84 per year | −2.49 to 0.81 | 0.295 |
| High school | Joint test of no level or trend change | F = 1.54 | n/a | 0.244 |
| Bachelor's | Immediate change in the gap at 1992 | −4.33 | −8.60 to −0.07 | 0.047 |
| Bachelor's | Change in the annual trend of the gap | −0.92 per year | −2.38 to 0.54 | 0.200 |
| Bachelor's | Joint test of no level or trend change | F = 4.67 | n/a | 0.025 |

The check that also omits 1992 gives the same conclusions. The full results are in the [results table](outputs/T_education/education_results.csv).

## Discussion

These results do not show that the ADA improved educational outcomes for adults with work-limiting disabilities relative to others. The high school gap narrowed during the period, but it was already narrowing before 1992 and the model finds no change at the break. The bachelor's gap widened, because the general rise in college completion did not reach adults with disabilities. The single result that is statistically significant, the level change in the bachelor's gap, should be read with caution. It falls in the same year as the CPS change in how education is recorded, and the matched measures used here are close but not identical to the definitions used before and after 1992.

The analysis has other limits. The pre-period contains only three years (1988 to 1990), so the pre-ADA trend is poorly estimated, and the disabled group has about 700 to 1,100 respondents per year, so its annual estimates are noisy. Disability is measured at the interview and may follow, rather than precede, a person's schooling, and people with less education may be more likely to report a work limitation. The work-disability measure also captures a narrower group than all people with disabilities. My interpretation is therefore that the data show no clear change in the education gap around 1992, while the ADA's separate contribution remains uncertain. This analysis covers one dimension of the project and does not by itself measure overall quality of life.

## Contribution

Thonyta Chhay completed the education data cleaning, analysis, figures, and written education findings. This statement describes the education work; the final group report should list each member's contribution separately.

## References

[1] IPUMS. (2026). *IPUMS CPS, Version 14.0* [Data set]. University of Minnesota. https://doi.org/10.18128/D030.V14.0. Extract created 1 December 2026.
