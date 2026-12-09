# Santi development synthesis: the Disability Development Index (DDI)
# Santiago Del Moral, ADA econometrics project (due 9 December 2026)
#
# Builds one Human Development Index (HDI) for disabled and one for non-disabled adults
# aged 25 to 64 from the team's three dimensions: earnings and high school completion
# (CPS ASEC) and 10-year survival (NHIS linked mortality). The DDI is disabled HDI over
# non-disabled HDI, built the way UNDP builds the Gender Development Index. An exact log
# decomposition shows how much each dimension moves the DDI from the years before Title I
# took effect (1988 to 1990) to the years after (1992 to 2007).
#
# Credits (definitions reused, not redone):
#   David Ndungu   earnings = INCWAGE + INCBUS + INCFARM, CPI-U deflator, DISABWRK coding,
#                  CPS sample filters, 1988 age-sex standardization.
#   Thonyta Chhay  high school and BA flags harmonized across the 1992 EDUC recode.
#   Zachary Dihel  NHIS disability from LATOTAL / LANY, 10-year mortality from MORTDODY.
#
# Read before interpreting:
#   * Two surveys, two definitions. CPS DISABWRK is a work limitation; NHIS LATOTAL / LANY
#     is any activity limitation. The DDI compares group averages, not the same people.
#     UNDP notes that overlapping inequalities need a single survey (TN 2, p. 7).
#   * Rows are calendar years. Earnings in row Y come from survey Y+1, because CPS earnings
#     refer to the year before the interview (David's income-year timing). Education and
#     health come from survey Y. Table 2 repeats the DDI with survey-year rows.
#   * 1991 is the transition year and is left out of the period means.
#   * Goalposts set the weights of a composite index (Ravallion 2012). Table 2 shows the DDI
#     with narrower health goalposts; report it next to any DDI result.
#
# Run from the repo root:  Rscript development_synthesis/Santi_Development_Synthesis.R
#   With both microdata files present, Stage 1 rebuilds the annual series and checks it
#   against David's and Thonyta's published numbers. Without them, the script reads the
#   saved development_synthesis/output/ddi_series.csv, which holds only weighted group
#   averages and counts.
#
# References
#   UNDP (2024). Human Development Report 2023/2024, Technical Notes.
#     https://hdr.undp.org/sites/default/files/2023-24_HDR/hdr2023-24_technical_notes.pdf
#     TN 1: goalposts, the natural zero and the education mean, p. 3; natural log of
#           income and geometric mean, p. 4.
#     TN 2: overlapping inequalities need all data from one survey, p. 7.
#     TN 3: the GDI as the ratio of female to male HDI, pp. 7-8.
#   Ravallion, M. (2012). Mashup indices of development. World Bank Research Observer
#     27(1), 1-32. https://doi.org/10.1596/15345
#   IPUMS CPS, Version 14.0. https://doi.org/10.18128/D030.V14.0
#   IPUMS NHIS, Version 8.2 (codebook healthcodebook.xml in this repo).

library(dplyr)
library(ggplot2)
library(sandwich)   

# ---- 0. Settings --------------------------------------------------------------------
if (!dir.exists("development_synthesis")) stop("Run from the repo root (see the header).")
# Paths can be overridden with Sys.setenv(), as in David's script.
cps_data  <- Sys.getenv("ADA_CPS_DATA",  "../Earnings and Educ/cps_00001.dat")
cps_ddi   <- Sys.getenv("ADA_CPS_DDI",   "../Earnings and Educ/cps_00001.xml")
nhis_data <- Sys.getenv("ADA_NHIS_DATA", "../Health Data/ADA_health.dat")
nhis_ddi  <- Sys.getenv("ADA_NHIS_DDI",  "healthcodebook.xml")
RUN_STAGE1 <- file.exists(cps_data) && file.exists(nhis_data)
out_dir <- "development_synthesis/output"
series_csv <- file.path(out_dir, "ddi_series.csv")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
TO_2017 <- 245.120 / 215.303  # CPI-U annual averages, 2017 over 2008 (BLS)
# Health sensitivity goalposts (Table 2). The pooled observed min and max would map the
# lowest survival to an index of 0, so the geometric mean is 0 and ln DDI is -Inf. A fixed
# narrow range below the observed minimum keeps the point of the check.
HEALTH_NARROW <- c(0.80, 1.00)

# ---- 1. Stage 1: microdata to one annual CSV (local only) ----------------------------
# One population for all dimensions: ages 25 to 64, survey years 1988 to 2008. Each level
# is standardized to the combined 1988 mix of 8 five-year age bands x sex (16 cells), as
# David and Thonyta do, separately in CPS and NHIS. Only aggregates leave this block.
# Output: one row per calendar year, level_g and n_level_g for g = 0 non-disabled, 1 disabled.
std_mean <- function(d, outcome) {
  ref <- d |> filter(YEAR == 1988) |> count(cell, wt = wt, name = "w") |> mutate(share = w / sum(w))
  out <- d |> group_by(year, disabled, cell) |>
    summarise(m = weighted.mean(.data[[outcome]], wt), n = n(), .groups = "drop") |>
    inner_join(select(ref, cell, share), by = "cell") |>
    group_by(year, disabled) |> summarise(value = sum(m * share), n = sum(n), cells = n(), .groups = "drop")
  stopifnot(all(out$cells == nrow(ref)))  # every year and group has every age-sex cell
  out
}
wide <- function(s, name) {
  w <- tidyr::pivot_wider(s, id_cols = year, names_from = disabled, values_from = c(value, n))
  setNames(w, c("year", paste0(name, "_", 0:1), paste0("n_", name, "_", 0:1)))
}
if (RUN_STAGE1) {
  library(ipumsr)
  # CPS ASEC. Codings copied from David_Income_Analysis.R and T_education_analysis.R.
  cps <- read_ipums_micro(read_ipums_ddi(cps_ddi), data_file = cps_data, verbose = FALSE,
    vars = c("YEAR", "ASECFLAG", "ASECWT", "AGE", "SEX", "EMPSTAT", "DISABWRK",
             "INCWAGE", "INCBUS", "INCFARM", "EDUC"))
  cps <- as.data.frame(lapply(cps, as.numeric)) |> filter(YEAR >= 1988, YEAR <= 2008)
  clean_income <- function(x) replace(x, x %in% c(99999998, 99999999), NA_real_)
  cpi <- data.frame(income_year = 1987:2008,  # BLS annual CPI-U, as in David's script
    cpi_u = c(113.6, 118.3, 124.0, 130.7, 136.2, 140.3, 144.5, 148.2, 152.4, 156.9, 160.5,
              163.0, 166.6, 172.2, 177.1, 179.9, 184.0, 188.9, 195.3, 201.6, 207.342, 215.303))
  cps <- cps |>
    mutate(across(c(INCWAGE, INCBUS, INCFARM), clean_income), income_year = YEAR - 1,
           disabled = case_when(DISABWRK == 1 ~ 0, DISABWRK == 2 ~ 1),  # missing stays NA
           hs = as.integer(EDUC >= 72), ba = as.integer(EDUC >= 110), wt = ASECWT) |>
    left_join(cpi, by = "income_year") |>
    mutate(real_earnings = (INCWAGE + INCBUS + INCFARM) * 215.303 / cpi_u)  # 2008 dollars
  # David's sample filters define the common CPS population for both CPS dimensions.
  common <- cps |>
    filter(ASECFLAG == 1, AGE >= 25, AGE <= 64, SEX %in% 1:2, !EMPSTAT %in% 0:1,
           ASECWT > 0, !is.na(disabled)) |>
    mutate(cell = interaction(cut(AGE, seq(24, 64, 5)), SEX))
  # Earnings go in the row of the year they were earned (survey year minus one).
  earn_pop <- common |> filter(!is.na(real_earnings)) |> mutate(year = income_year)
  edu_pop <- common |> filter(EDUC > 1, EDUC < 999) |> mutate(year = YEAR)
  # Thonyta's own population (ages 25-34, her filters, sex x two age bands): Table 2 and validation.
  thon_pop <- cps |> filter(AGE >= 25, AGE <= 34, DISABWRK %in% 1:2, EDUC > 1, EDUC < 999) |>
    mutate(year = YEAR, cell = paste(SEX, AGE <= 29))
  n_david <- nrow(earn_pop)
  series_list <- list(wide(std_mean(earn_pop, "real_earnings"), "earn"),
    wide(std_mean(edu_pop, "hs"), "hs"), wide(std_mean(edu_pop, "ba"), "ba"),
    wide(std_mean(thon_pop, "hs"), "hsy"), wide(std_mean(thon_pop, "ba"), "bay"))
  rm(cps, common, earn_pop, edu_pop, thon_pop); invisible(gc())

  # NHIS with linked mortality. Codings copied from Zack's script.
  nhis <- read_ipums_micro(read_ipums_ddi(nhis_ddi), data_file = nhis_data, verbose = FALSE,
    vars = c("YEAR", "MORTWT", "MORTELIG", "MORTSTAT", "MORTDODY", "AGE", "SEX", "LATOTAL", "LANY"))
  nhis <- as.data.frame(lapply(nhis, as.numeric)) |>
    filter(YEAR >= 1988, YEAR <= 2008, AGE >= 25, AGE <= 64, SEX %in% 1:2,
           MORTELIG == 1, MORTWT > 0) |>
    mutate(disabled = case_when(YEAR <= 1996 & LATOTAL %in% 1:3 ~ 1, YEAR <= 1996 & LATOTAL == 5 ~ 0,
                                YEAR >= 1997 & LANY == 10 ~ 1, YEAR >= 1997 & LANY %in% c(20, 21) ~ 0),
           MORTDODY = na_if(MORTDODY, 9999),
           survived = 1 - as.integer(MORTSTAT == 1 & !is.na(MORTDODY) & MORTDODY <= YEAR + 10),
           year = YEAR, wt = MORTWT, cell = interaction(cut(AGE, seq(24, 64, 5)), SEX)) |>
    filter(!is.na(disabled))
  series_list <- c(series_list, list(wide(std_mean(nhis, "survived"), "surv")))
  rm(nhis); invisible(gc())

  ddi_series <- Reduce(function(a, b) full_join(a, b, by = "year"), series_list) |>
    arrange(year) |> mutate(transition_1991 = year == 1991)
  write.csv(ddi_series, series_csv, row.names = FALSE)
}

# ---- 2. Annual series -----------------------------------------------------------------
# Read back from the CSV in both modes, so a run without microdata gives the same numbers.
if (!file.exists(series_csv)) stop("No microdata found and no saved ", series_csv)
ddi_series <- read.csv(series_csv)
# Analysis window: years where all three dimensions are observed (1988 to 2007).
level_cols <- paste0(rep(c("earn", "hs", "ba", "hsy", "surv"), each = 2), c("_0", "_1"))
need <- c("earn_0", "earn_1", "hs_0", "hs_1", "surv_0", "surv_1")
annual <- ddi_series[complete.cases(ddi_series[need]), c("year", level_cols)]

# ---- 3. Dimension indices, HDI by group, DDI -------------------------------------------
# HDR 2023/24 Technical Note 1: income goalposts $100 and $75,000 in 2017 PPP dollars
# (equal to US dollars for the US), p. 3; natural log of income and geometric mean, p. 4.
# Health uses 10-year survival with goalposts 0 and 1: 0 is a natural zero, as 20 years
# is for life expectancy in the HDI (p. 3). Education uses the HS share, goalposts 0 and 1.
# Technical Note 3, pp. 7-8: GDI = female HDI / male HDI. Here DDI = disabled / non-disabled.
dim_lab <- c(inc = "Earnings", edu = "High school", health = "10-year survival")
dim_index <- function(d, g, edu = "hs", gp = c(0, 1)) {
  v <- function(name) d[[paste0(name, "_", g)]]
  cbind(inc    = (log(v("earn") * TO_2017) - log(100)) / (log(75000) - log(100)),
        # "hsba" averages the HS and BA indices, as the HDI averages its two schooling
        # indices arithmetically (TN 1, p. 3).
        edu    = switch(edu, hs = v("hs"), hsy = v("hsy"), hsba = (v("hs") + v("ba")) / 2),
        health = (v("surv") - gp[1]) / (gp[2] - gp[1]))
}
ddi_parts <- function(d, edu = "hs", gp = c(0, 1), agg = "geometric") {
  I0 <- dim_index(d, 0, edu, gp); I1 <- dim_index(d, 1, edu, gp)
  stopifnot(all(I0 > 0), all(I1 > 0))
  hdi <- if (agg == "geometric") function(I) exp(rowMeans(log(I))) else rowMeans
  # Exact decomposition: ln DDI = (1/3) * sum over dimensions of ln(I_disabled / I_non-disabled)
  list(I0 = I0, I1 = I1, hdi0 = hdi(I0), hdi1 = hdi(I1), ddi = hdi(I1) / hdi(I0),
       contrib = log(I1 / I0) / ncol(I0))
}
# Period levels are equal-weight means of annual levels, 1991 omitted, as in the findings.
period_means <- function(d) {
  d |> filter(year != 1991) |>
    mutate(period = factor(if_else(year < 1992, "pre", "post"), c("pre", "post"))) |>
    group_by(period) |> summarise(across(all_of(level_cols), mean)) |> as.data.frame()
}
A <- ddi_parts(annual)
annual$ddi <- A$ddi
periods <- period_means(annual)
Ap <- ddi_parts(periods)
decomp_period <- Ap$contrib[2, ] - Ap$contrib[1, ]                    # post minus pre
decomp_year <- sweep(A$contrib, 2, A$contrib[annual$year == 1988, ])  # change since 1988

# Table 1: levels, indices and composite by group and period, then the decomposition.
t1_names <- c("period", "group", "earnings_2008usd", "hs_share", "survival",
              paste0("index_", names(dim_lab)), "composite")
lv <- function(g) periods[paste0(c("earn", "hs", "surv"), "_", g)]
t1 <- function(group, levels, I, comp) setNames(data.frame(periods$period, group, levels, I, comp), t1_names)
table1 <- rbind(t1("Non-disabled", lv(0), Ap$I0, Ap$hdi0), t1("Disabled", lv(1), Ap$I1, Ap$hdi1),
  t1("Ratio disabled / non-disabled (composite = DDI)", lv(1) / lv(0), Ap$I1 / Ap$I0, Ap$ddi),
  setNames(data.frame("post minus pre", "Contribution to change in ln DDI", NA, NA, NA,
                      t(decomp_period), sum(decomp_period)), t1_names))

# ---- 4. Table 2: the DDI under alternative choices ---------------------------------------
sens <- function(label, d = annual, ...) {
  p <- ddi_parts(period_means(d), ...)
  data.frame(variant = label, ddi_pre = p$ddi[1], ddi_post = p$ddi[2], change_ln_ddi = diff(log(p$ddi)))
}
# Survey-year rows (the brief's original timing): row Y holds calendar Y-1 earnings.
survey_rows <- ddi_series |> arrange(year) |>
  mutate(earn_0 = dplyr::lag(earn_0), earn_1 = dplyr::lag(earn_1))
survey_rows <- survey_rows[complete.cases(survey_rows[need]), c("year", level_cols)]
table2 <- rbind(sens("Main"),
  sens("Education: mean of HS and BA indices", edu = "hsba"),
  sens("Education: HS share, ages 25 to 34 (Thonyta's population)", edu = "hsy"),
  sens("Health: goalposts 0.80 to 1.00", gp = HEALTH_NARROW),
  sens("Aggregation: arithmetic mean", agg = "arithmetic"),
  sens("Timing: survey-year rows", d = survey_rows))

library(sandwich)   # add beside library(dplyr) and library(ggplot2) at the top

# ---- 4b. Break test on ln DDI at 1992 -----------------------------------------------
# Same fixed-break model as David's and Thonyta's: ln DDI on a trend, a post-1992 level
# change and a post-1992 trend change, 1991 omitted, Newey-West errors (lag 1).
# H0: no change at 1992 (level change = 0 and trend change = 0), joint Wald F test.
bt <- data.frame(y = log(annual$ddi), t = annual$year - 1992,
                 post = as.integer(annual$year >= 1992))[annual$year != 1991, ]
m_brk <- lm(y ~ t + post + t:post, data = bt)
V_brk <- NeweyWest(m_brk, lag = 1, prewhite = FALSE, adjust = TRUE)
b_brk <- coef(m_brk)[c("post", "t:post")]
F_brk <- as.numeric(t(b_brk) %*% solve(V_brk[names(b_brk), names(b_brk)], b_brk)) / 2
p_brk <- pf(F_brk, 2, df.residual(m_brk), lower.tail = FALSE)
cat(sprintf("Break test on ln DDI at 1992: F(2, %d) = %.2f, p = %.2f. %s\n",
            df.residual(m_brk), F_brk, p_brk,
            if (p_brk < 0.05) "Reject the null of no change at 1992 (5% level)."
            else "Fail to reject the null of no change at 1992 (5% level)."))
                       
# ---- 5. Figures (David's style: dashed line at 1992, yellow shading for 1991) -----------
cols <- setNames(c("#2a78d6", "#eb6834", "#1baf7a"), dim_lab)
x_lab <- "Calendar year (earnings year for income; survey year for education and health)"
shade <- "Yellow: 1991, the transition year left out of the period means. Blue: 1992 onward."
base_plot <- function() {
  ggplot() +
    annotate("rect", xmin = 1990.5, xmax = 1991.5, ymin = -Inf, ymax = Inf, fill = "#FFF2CC") +
    annotate("rect", xmin = 1992, xmax = Inf, ymin = -Inf, ymax = Inf, fill = "#EDF3F8") +
    geom_vline(xintercept = 1992, linetype = "dashed", colour = "grey40") +
    scale_x_continuous(breaks = c(1988, 1992, 1996, 2000, 2004, 2008)) +
    theme_minimal(base_size = 12) +
    theme(legend.position = "bottom", panel.grid.minor = element_blank(),
          plot.title = element_text(face = "bold"), plot.caption = element_text(hjust = 0))
}
save_svg <- function(p, file) ggsave(file.path(out_dir, file), p, device = grDevices::svg, width = 10.5, height = 7)
# The DDI is never shown alone: both subtitles carry the decomposition.
decomp_txt <- paste0("Change in ln DDI, pre to post: ", sprintf("%+.4f", sum(decomp_period)), " = ",
  paste(sprintf("%s %+.4f", dim_lab, decomp_period), collapse = ", "))
# Figure 1: the annual DDI, with the period DDI from Table 1 as dashed lines.
period_ddi <- data.frame(x0 = c(min(annual$year), 1992), x1 = c(1990, max(annual$year)), ddi = Ap$ddi)
fig1 <- base_plot() +
  geom_segment(data = period_ddi, aes(x = x0, xend = x1, y = ddi, yend = ddi),
               colour = "grey20", linetype = "longdash", linewidth = .8) +
  geom_line(data = annual, aes(year, ddi), colour = "#2a78d6", linewidth = .7) +
  geom_point(data = annual, aes(year, ddi), colour = "#2a78d6", size = 2) +
  labs(title = "Figure 1. Disability Development Index (disabled HDI / non-disabled HDI)",
       subtitle = decomp_txt, x = x_lab, y = "DDI (1 = parity)",
       caption = sprintf("Dashed lines: DDI from period-mean levels (Table 1), %.3f pre and %.3f post.\n%s",
                         Ap$ddi[1], Ap$ddi[2], shade))
# Figure 2: each dimension's contribution to ln DDI, relative to 1988; points are the total.
decomp_long <- bind_rows(lapply(names(dim_lab), function(d)
  data.frame(year = annual$year, dimension = dim_lab[[d]], value = decomp_year[, d])))
fig2 <- base_plot() +
  geom_col(data = decomp_long, aes(year, value, fill = dimension), width = .8, colour = "white", linewidth = .4) +
  geom_point(data = data.frame(year = annual$year, total = rowSums(decomp_year)),
             aes(year, total, shape = "Total change in ln DDI"), size = 2.5) +
  geom_hline(yintercept = 0, colour = "grey40") +
  scale_fill_manual(values = cols, breaks = names(cols), name = NULL) + scale_shape_manual(values = 16, name = NULL) +
  labs(title = "Figure 2. Change in ln DDI since 1988, by dimension", subtitle = decomp_txt,
       x = x_lab, y = "Contribution to ln DDI relative to 1988", caption = shade)
save_svg(fig1, "figure_1_ddi.svg"); save_svg(fig2, "figure_2_decomposition.svg")

# ---- 6. Save tables and print aggregates ------------------------------------------------
write.csv(table1, file.path(out_dir, "table_1_indices.csv"), row.names = FALSE)
write.csv(table2, file.path(out_dir, "table_2_sensitivity.csv"), row.names = FALSE)
print(table1, digits = 4, row.names = FALSE); print(table2, digits = 4, row.names = FALSE)

# ---- 7. Validation against teammates' published numbers (after Stage 1 only) ------------
if (RUN_STAGE1) {
  # David: income years 1987-2007; period means from Income_Findings.md (pre = 1987-1990,
  # post = 1992-2007, rounded to dollars).
  inc <- filter(ddi_series, !is.na(earn_0)); pre <- inc$year <= 1990; post <- inc$year >= 1992
  david <- data.frame(check = c("Person-year records", "Non-disabled, pre", "Disabled, pre",
                                "Non-disabled, post", "Disabled, post"),
    rebuilt = c(n_david, mean(inc$earn_0[pre]), mean(inc$earn_1[pre]),
                mean(inc$earn_0[post]), mean(inc$earn_1[post])),
    published = c(1822116, 34534, 9636, 38368, 7655))
  david$difference <- david$rebuilt - david$published
  # Thonyta: ages 25-34, survey years 1988-2008, from outputs/T_education/education_series.csv.
  pub <- read.csv("outputs/T_education/education_series.csv")
  mine <- ddi_series[match(pub$YEAR, ddi_series$year), ]
  thonyta <- data.frame(series = c("HS non-disabled", "HS disabled", "BA non-disabled",
      "BA disabled", "n non-disabled", "n disabled"),
    max_abs_difference = c(max(abs(100 * mine$hsy_0 - pub$hs_0)), max(abs(100 * mine$hsy_1 - pub$hs_1)),
      max(abs(100 * mine$bay_0 - pub$ba_0)), max(abs(100 * mine$bay_1 - pub$ba_1)),
      max(abs(mine$n_hsy_0 - pub$n_0)), max(abs(mine$n_hsy_1 - pub$n_1))))
  print(david, digits = 7, row.names = FALSE); print(thonyta, digits = 4, row.names = FALSE)
}
