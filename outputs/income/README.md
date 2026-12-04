# Income figures and results

This folder contains the two figures and one table used in [David's income findings](../../Income_Findings.md). The [R script](../../David_Income_Analysis.R) produces all three files from the local IPUMS data. See the [income guide](../../Income_README.md) for the setup and method.

Figure 1 compares average annual earnings after adjusting age and sex composition. Figure 2 shows the earnings gap and the trends fitted around 1992. In both figures, the dashed line marks 1992, yellow shading identifies the omitted 1991 income year, and blue shading marks 1992 onward. The shading identifies periods, not confidence intervals.

![Figure 1. Annual earnings by work-disability status](figure_1_earnings.svg)

![Figure 2. Earnings gap around the 1992 break](figure_2_earnings_gap.svg)

[Table 1: structural-break estimates and joint tests](income_results.csv) contains the main model and the check that also leaves out 1992. Its p-values are approximate, and the analysis does not establish a causal ADA effect.

No individual-level IPUMS data are stored in this folder.
