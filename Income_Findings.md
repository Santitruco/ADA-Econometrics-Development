# Income: did the earnings gap change around 1992?

## Methods

For the income part of our project, I compare annual earnings among civilian adults aged 25–64 with and without a work-limiting disability. The data come from IPUMS CPS ASEC [1]. Earnings include wages and income from a person's business or farm. I keep zero earnings and business losses because leaving out people with no earnings would miss an important part of the difference between the groups. I use the survey's person weights and adjust the amounts for inflation, expressing all earnings in 2008 dollars [2].

The comparison contains 1,822,116 person-year records from the 1988–2008 surveys. These surveys report earnings for 1987–2007. Work-disability status is unavailable in the 1986–1987 surveys, so those years cannot enter this comparison. I also account for age and sex by giving both groups the combined 1988 age and sex composition in every year. I then estimate whether the earnings gap changes in level or trend around 1992. The main model excludes income year 1991, following the proposal's choice of a transition year. A check also excludes 1992, since implementation began during that year.

## Results

Figure 1 shows that the two groups move further apart over the study period. Adjusted average earnings for adults without a work-limiting disability rise from about $34,534 in the pre period to $38,368 in the post period. For adults with a work-limiting disability, the corresponding averages fall from about $9,636 to $7,655. These figures average the annual group means equally within each period: 1987–1990 before the break and 1992–2007 after it. The periods have different lengths, so this comparison is descriptive.

![Figure 1. Annual earnings by work-disability status](outputs/income/figure_1_earnings.svg)

*Figure 1. Mean annual earnings, adjusted for age and sex and expressed in 2008 dollars. The dashed line marks 1992. Yellow shading identifies 1991, which is shown in the descriptive data but omitted from the break model. Blue shading marks 1992 onward.*

Figure 2 shows the difference between the groups and the trends fitted by the main model. The gap is calculated as earnings in the work-disability group minus earnings in the other group. More negative values therefore mean a larger earnings disadvantage. The fitted post-period trend moves downward, which suggests that the disadvantage widened during this period.

![Figure 2. Earnings gap around the 1992 break](outputs/income/figure_2_earnings_gap.svg)

*Figure 2. The adjusted earnings gap and fitted trends before and after 1992. The model omits 1991. The background colours identify periods; they are not confidence bands.*

Table 1 separates an immediate change in the gap from a change in its annual trend. The estimated immediate change is about −$1,035, but its confidence interval includes zero. The trend change is about −$657 per year and is statistically significant under the model's approximate standard-error assumptions. The joint test also rejects no change in either term. When I leave out both 1991 and 1992, the estimated trend change remains negative, at about −$623 per year. The full results for both versions are in the [results table](outputs/income/income_results.csv).

*Table 1. Main structural-break results. Confidence intervals and p-values use approximate Newey–West inference.*

| Result | Estimate | Approximate 95% confidence interval | Approximate p-value |
|---|---:|---:|---:|
| Immediate change in the gap at 1992 | −$1,035 | −$2,749 to $678 | 0.219 |
| Change in the annual trend of the gap | −$657 per year | −$888 to −$426 | <0.001 |
| Joint test of no level or trend change | F = 39.24 | — | <0.001 |

## Discussion

These results do not show an improvement in relative earnings for the work-disability group after 1992. Instead, the observed earnings gap becomes larger. However, this does not establish that the ADA caused the gap to widen. There are only four pre-period years, and recessions, changes in the CPS and changes in who reports a work limitation may also affect the results. Disability is measured at the interview, while earnings refer to the previous year. The work-disability measure also captures a narrower group than all people with disabilities.

The model uses approximate standard errors for a short annual series, rather than full CPS survey-design standard errors. Adjusting age and sex does not account for every difference between the groups. My interpretation is therefore that the analysis identifies a change in the observed earnings trend, while the ADA's separate contribution remains uncertain. This income analysis covers one part of the project and does not by itself measure overall quality of life.

## Contribution

David Njihia Ndungu obtained the CPS extract and completed the income data cleaning, inflation adjustment, analysis, figures and written income findings. This statement describes the income work; the final group report should list each member's full contribution separately.

## References

[1] IPUMS. (2026). *IPUMS CPS, Version 14.0* [Data set]. University of Minnesota. https://doi.org/10.18128/D030.V14.0. Extract created 1 December 2026.

[2] U.S. Bureau of Labor Statistics. (2024). *Historical Consumer Price Index for All Urban Consumers: U.S. city average, all items*. https://www.bls.gov/cpi/tables/supplemental-files/historical-cpi-u-202402.pdf.
