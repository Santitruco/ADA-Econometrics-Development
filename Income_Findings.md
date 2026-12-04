# Income results — first analysis

I use IPUMS CPS ASEC data to compare annual earnings among civilian adults aged 25–64 with and without a work-limiting disability. Earnings include wages, non-farm business income and farm income. I retain zero earnings and business losses, so this comparison includes differences in earning participation as well as earnings among people who work. All dollar figures below are in 2008 dollars.

The script ran successfully on the group's uploaded `cps_00001.dat.gz` and its XML codebook. The disability comparison includes **1,822,116 person-year observations** from survey years 1988–2008. This is repeated cross-sectional data, not 1.8 million distinct people followed over time.

## What the descriptive results show

These are equal-year averages of the survey-weighted annual means after holding age and sex composition fixed at the combined 1988 population.

| Group | Pre period: income 1987–1990 | Post period: income 1992–2007 |
|---|---:|---:|
| No work-limiting disability | $34,534 | $38,368 |
| Work-limiting disability | $9,636 | $7,655 |
| Gap: disabled minus non-disabled | −$24,898 | −$30,713 |

The earnings disadvantage is larger in the post period. This is a descriptive comparison across periods of different lengths; it does not isolate the ADA's effect.

The unadjusted annual percentage with positive net earnings averages **37.3% before and 30.8% after** for the work-disability group, compared with **84.4% and 85.7%** for the other group. Positive earnings are not the same as being employed at the survey interview.

## What the structural-break model shows

My main model uses the annual age/sex-standardized earnings gap, with a break at income year 1992. It allows both the gap's level and its trend to change. Income year 1991 is excluded.

| Term | Estimate | Approximate 95% interval | Approximate p-value |
|---|---:|---:|---:|
| Immediate level change in gap at 1992 | −$1,035 | −$2,749 to $678 | 0.219 |
| Change in annual trend of gap | −$657 per year | −$888 to −$426 | <0.001 |

The immediate level change is not statistically clear. The fitted trend becomes more negative after the break: the model estimates a widening of the earnings disadvantage by about $657 more per year relative to the pre-period trend. This is a change in the **difference between groups**, not a claim that every disabled person's earnings fell by $657 each year.

The joint test of no level or trend break gives an approximate F statistic of **39.24** and p-value **6.76 × 10⁻⁷**. The evidence for a break in this model is driven primarily by the trend term. Omitting both 1991 and 1992 gives a trend-change estimate of approximately **−$623 per year**, also negative.

## How I would explain the finding in the report

> My initial results do not show a narrowing of the earnings gap after 1992. After adjusting for age and sex composition, I find that the gap becomes more negative over the post period. The structural-break model identifies a change in the trend rather than a clear immediate jump. I interpret this as evidence of a change in the observed earnings gap around the study period, rather than evidence that the ADA caused earnings to decline.

## Limits and checks before a final conclusion

1. **Short pre period:** work-disability status is unavailable in the 1986–1987 surveys. After matching income reference years and excluding 1991 income, only four pre-period annual observations remain. The fitted pre trend is therefore fragile.
2. **Timing:** the 1986–2008 surveys contain income earned in 1985–2007. The disability comparison covers earnings years 1987–2007. Actual 2008 earnings would require the 2009 ASEC. The main break follows the proposal's 1992 date, with 1992 treated as a transition-year sensitivity.
3. **Disability definition:** the CPS variable measures work limitation, not every disability or legal eligibility under the ADA. Work capacity and earnings are related by construction. The classification can also change with incentives, reporting and group composition.
4. **Interview versus earnings year:** disability is measured at interview, after the year in which the income was earned. The groups do not represent a fixed treatment population followed through time.
5. **Other changes:** recessions, CPS survey changes and changing treatment of high incomes may affect the series. The model does not isolate these effects. Before interpreting the break causally, the group should examine survey-redesign timing, alternative trend specifications and additional observable composition changes.
6. **Approximate inference:** HAC errors address dependence in the short annual gap series. They do not reproduce full CPS survey-design inference. The small number of pre years makes the p-values particularly sensitive to the trend and error assumptions.
7. **Scope:** the model standardizes age and sex. It does not establish that the groups are otherwise comparable. Education and current employment are not included as controls in the main model because they may be part of the pathway and education measurement changes in 1992.

The annual plots and CSV tables are in `outputs/income/`. `Income_README.md` documents the exact choices and the sources. `David_Income_Analysis.R` reproduces every numerical result above from the local microdata; no raw or cleaned individual-level data are included in this package.
