# David Ndungu — ADA project: income analysis
# Open the group's .Rproj, then source this file from the project root.
# One-time setup: install.packages(c("ipumsr", "sandwich"))
# This script writes aggregate results only; it never exports person records.

needed <- c("ipumsr", "sandwich")
missing_packages <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_packages)) {
  stop("Install these packages first: ", paste(missing_packages, collapse = ", "))
}

# 1. Files and analysis choices ---------------------------------------------
# Optional environment variables let members keep their data outside the repo.
ddi_path <- Sys.getenv("ADA_CPS_DDI", unset = "")
data_path <- Sys.getenv("ADA_CPS_DATA", unset = "")
out_dir <- Sys.getenv("ADA_INCOME_OUTPUT", unset = "outputs/income")
first_existing <- function(paths) {
  found <- paths[file.exists(paths)]
  if (length(found)) found[1] else ""
}
if (!nzchar(ddi_path)) {
  ddi_path <- first_existing(c("davidcodebook.xml", "cps_00001.xml",
                              "data/documentation/davidcodebook.xml",
                              "data/documentation/cps_00001.xml"))
}
if (!nzchar(data_path)) {
  data_path <- first_existing(c("data/raw/cps_00001.dat.gz", "data/raw/cps_00001.dat",
                               "cps_00001.dat.gz", "cps_00001.dat"))
}
if (!nzchar(ddi_path) || !nzchar(data_path)) {
  stop("Open the group's R project. Keep davidcodebook.xml in the project root, ",
       "and cps_00001.dat.gz (or .dat) in data/raw/. See Income_README.md.")
}
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
save_csv <- function(x, name) {
  write.csv(x, file.path(out_dir, name), row.names = FALSE, na = "")
}
age_min <- 25
age_max <- 64
break_year <- 1992L
base_cpi <- 215.303 # 2008 CPI-U annual average; all dollar results are 2008 dollars.

# BLS, CPI-U, all items, US city average, not seasonally adjusted.
# Source (annual averages):
# https://www.bls.gov/cpi/tables/supplemental-files/historical-cpi-u-202402.pdf
# Values before 2007 are reported to one decimal in that historical table.
# Income in ASEC is for YEAR - 1, so these cover income years 1985–2007.
cpi <- data.frame(
  income_year = 1985:2008,
  cpi_u = c(107.6, 109.6, 113.6, 118.3, 124.0, 130.7, 136.2, 140.3,
            144.5, 148.2, 152.4, 156.9, 160.5, 163.0, 166.6, 172.2,
            177.1, 179.9, 184.0, 188.9, 195.3, 201.6, 207.342, 215.303)
)
save_csv(cpi, "cpi_u_reference.csv")

# 2. Import only the variables needed for income -----------------------------
ddi <- ipumsr::read_ipums_ddi(ddi_path)
cps <- ipumsr::read_ipums_micro(
  ddi, data_file = data_path,
  vars = c("YEAR", "AGE", "SEX", "ASECFLAG", "ASECWT", "DISABWRK",
           "INCWAGE", "INCBUS", "INCFARM", "INCTOT", "EMPSTAT"),
  verbose = FALSE
)
# ipumsr applies implied decimal places in the DDI, including ASECWT.
cps <- as.data.frame(lapply(cps, as.numeric))
stopifnot(all(1986:2008 %in% unique(cps$YEAR)), all(cps$ASECFLAG == 1))

# 3. Cleaning ---------------------------------------------------------------
# Keep genuine zeros and negative business/farm income. Do not turn missing
# components into zero: an incomplete sum remains missing.
clean_money <- function(x, niu) {
  x[x %in% c(niu, niu - 1)] <- NA_real_
  x
}
cps$INCWAGE <- clean_money(cps$INCWAGE, 99999999)
cps$INCBUS <- clean_money(cps$INCBUS, 99999999)
cps$INCFARM <- clean_money(cps$INCFARM, 99999999)
cps$INCTOT <- clean_money(cps$INCTOT, 999999999)
cps$earnings_nominal <- cps$INCWAGE + cps$INCBUS + cps$INCFARM
cps$income_year <- cps$YEAR - 1L
cps$cpi_u <- cpi$cpi_u[match(cps$income_year, cpi$income_year)]
stopifnot(!anyNA(cps$cpi_u))
cps$earnings_real <- cps$earnings_nominal * base_cpi / cps$cpi_u
cps$wages_real <- cps$INCWAGE * base_cpi / cps$cpi_u
cps$total_income_real <- cps$INCTOT * base_cpi / cps$cpi_u
cps$disabled <- ifelse(cps$DISABWRK == 1, 0L,
                       ifelse(cps$DISABWRK == 2, 1L, NA_integer_))
# Enforce unavailability in early years, even if another import maps blanks to 0.
cps$disabled[cps$YEAR < 1988] <- NA_integer_
cps$group <- ifelse(cps$disabled == 1, "Work-limiting disability",
                    ifelse(cps$disabled == 0, "No work-limiting disability", NA_character_))

# Working-age civilians, including people not employed at the interview.
# Filtering to currently employed people would remove an important earnings margin.
adults <- subset(cps, YEAR >= 1986 & YEAR <= 2008 & AGE >= age_min & AGE <= age_max &
                   SEX %in% c(1, 2) & !is.na(ASECWT) & ASECWT > 0 &
                   !is.na(EMPSTAT) & EMPSTAT != 0 & EMPSTAT != 1)
rm(cps)
invisible(gc())

flow <- data.frame(
  step = c("Eligible civilian adults aged 25–64",
           "Of these, observed disability status",
           "Of these, complete earnings components"),
  records = c(nrow(adults), sum(!is.na(adults$disabled)),
              sum(!is.na(adults$disabled) & !is.na(adults$earnings_real)))
)
save_csv(flow, "sample_flow.csv")
audit <- do.call(rbind, lapply(split(adults, adults$YEAR), function(z) {
  data.frame(survey_year = z$YEAR[1], income_year = z$income_year[1], n = nrow(z),
             disability_unavailable = sum(is.na(z$disabled)),
             no_work_disability = sum(z$disabled == 0, na.rm = TRUE),
             work_disability = sum(z$disabled == 1, na.rm = TRUE),
             missing_earnings = sum(is.na(z$earnings_real)),
             negative_earnings = sum(z$earnings_real < 0, na.rm = TRUE),
             zero_earnings = sum(z$earnings_real == 0, na.rm = TRUE))
}))
save_csv(audit, "data_audit_by_year.csv")

# 4. Weighted annual summaries ----------------------------------------------
wmean <- function(x, w) {
  ok <- is.finite(x) & is.finite(w) & w > 0
  if (!any(ok)) return(NA_real_)
  weighted.mean(x[ok], w[ok])
}
wmedian <- function(x, w) {
  ok <- is.finite(x) & is.finite(w) & w > 0
  x <- x[ok]; w <- w[ok]
  if (!length(x)) return(NA_real_)
  o <- order(x); x <- x[o]; w <- w[o]
  x[which(cumsum(w) >= sum(w) / 2)[1]]
}
summarize_year <- function(z) {
  data.frame(survey_year = z$YEAR[1], income_year = z$income_year[1],
             n = nrow(z), earnings_observed = sum(!is.na(z$earnings_real)),
             weighted_population = sum(z$ASECWT),
             mean_earnings = wmean(z$earnings_real, z$ASECWT),
             median_earnings = wmedian(z$earnings_real, z$ASECWT),
             share_positive_earnings = wmean(as.numeric(z$earnings_real > 0), z$ASECWT),
             mean_positive_earnings = wmean(
               ifelse(z$earnings_real > 0, z$earnings_real, NA_real_), z$ASECWT),
             mean_wages = wmean(z$wages_real, z$ASECWT),
             mean_total_income = wmean(z$total_income_real, z$ASECWT))
}
overall <- do.call(rbind, lapply(split(adults, adults$YEAR), summarize_year))
save_csv(overall, "overall_income_by_year.csv")
analysis <- subset(adults, !is.na(disabled))
annual <- do.call(rbind, lapply(split(analysis, list(analysis$YEAR, analysis$disabled),
                                    drop = TRUE), function(z) {
  cbind(summarize_year(z), disabled = z$disabled[1], group = z$group[1])
}))
annual <- annual[order(annual$survey_year, annual$disabled), ]
save_csv(annual, "income_by_year_disability.csv")

# 5. Fix age/sex composition at the combined 1988 population ------------------
# This adjusts composition without controlling for education or employment,
# which may themselves be related to the pathway being studied.
analysis$age_band <- cut(analysis$AGE, breaks = seq(24, 64, 5), right = TRUE)
analysis$cell <- interaction(analysis$age_band, analysis$SEX, drop = TRUE)
reference <- subset(analysis, YEAR == 1988)
reference_weights <- tapply(reference$ASECWT, reference$cell, sum)
reference_weights <- reference_weights / sum(reference_weights)
stopifnot(length(reference_weights) == 16, all(is.finite(reference_weights)))
save_csv(data.frame(age_sex_cell = names(reference_weights),
                    reference_share = as.numeric(reference_weights)),
         "standardization_reference_weights.csv")
standardize <- function(z, variable) {
  cell_mean <- tapply(seq_len(nrow(z)), z$cell, function(i) {
    wmean(z[[variable]][i], z$ASECWT[i])
  })
  aligned <- cell_mean[names(reference_weights)]
  if (any(!is.finite(aligned))) stop("A standardization cell has no valid outcome.")
  sum(aligned * reference_weights)
}
standardized <- do.call(rbind, lapply(
  split(analysis, list(analysis$YEAR, analysis$disabled), drop = TRUE), function(z) {
    data.frame(survey_year = z$YEAR[1], income_year = z$income_year[1],
               disabled = z$disabled[1],
               standardized_earnings = standardize(z, "earnings_real"),
               standardized_wages = standardize(z, "wages_real"),
               standardized_total_income = standardize(z, "total_income_real"))
  }))
save_csv(standardized, "age_sex_standardized_income.csv")
annual <- merge(annual, standardized, by = c("survey_year", "income_year", "disabled"))
no_dis <- subset(annual, disabled == 0)
dis <- subset(annual, disabled == 1)
stopifnot(identical(no_dis$survey_year, dis$survey_year))
gaps <- data.frame(survey_year = dis$survey_year, income_year = dis$income_year,
                  earnings_gap = dis$mean_earnings - no_dis$mean_earnings,
                  standardized_gap = dis$standardized_earnings - no_dis$standardized_earnings,
                  standardized_wage_gap = dis$standardized_wages - no_dis$standardized_wages,
                  standardized_total_income_gap =
                    dis$standardized_total_income - no_dis$standardized_total_income,
                  positive_earnings_gap_pp = 100 *
                    (dis$share_positive_earnings - no_dis$share_positive_earnings))
gaps <- gaps[order(gaps$income_year), ]
save_csv(gaps, "annual_disability_income_gaps.csv")

# 6. Comparative interrupted time series / structural break ------------------
# Gap = disabled mean minus non-disabled mean (negative means lower earnings).
# gap_t = a + b*t + c*post + d*t*post + error_t, t = income_year - 1992.
# c is the fitted gap-level change at the break; d is its trend change.
# Income year 1991 is omitted to match the proposal's transition-year choice.
# 1992 is a partial implementation year: a full-year sensitivity drops it too.
# HAC SEs allow dependence in annual gaps; the annual series is short, so all
# inference is exploratory, not full CPS survey-design inference or causal proof.
fit_break <- function(df, outcome, label, full_year = FALSE) {
  z <- df[df$income_year != 1991, ]
  if (full_year) z <- z[z$income_year != 1992, ]
  z$t <- z$income_year - break_year
  z$post <- as.integer(z$income_year >= if (full_year) 1993 else 1992)
  z$y <- z[[outcome]]
  z <- z[is.finite(z$y), ]
  stopifnot(sum(z$post == 0) >= 3, sum(z$post == 1) >= 3)
  model <- lm(y ~ t + post + t:post, data = z)
  V <- sandwich::NeweyWest(model, lag = 1, prewhite = FALSE, adjust = TRUE)
  b <- coef(model); se <- sqrt(diag(V)); df_resid <- df.residual(model)
  crit <- qt(0.975, df_resid)
  tab <- data.frame(model = label, term = names(b), estimate = unname(b),
                    std_error_HAC = unname(se),
                    conf_low = unname(b - crit * se), conf_high = unname(b + crit * se),
                    p_value_approx = 2 * pt(-abs(b / se), df_resid),
                    annual_observations = nobs(model),
                    pre_years = sum(z$post == 0), post_years = sum(z$post == 1))
  ix <- match(c("post", "t:post"), names(b))
  F_stat <- as.numeric(t(b[ix]) %*% solve(V[ix, ix], b[ix]) / 2)
  joint <- data.frame(model = label, test = "No level or slope break in disability gap",
                      F_approx = F_stat, numerator_df = 2, denominator_df = df_resid,
                      p_value_approx = pf(F_stat, 2, df_resid, lower.tail = FALSE))
  z$fitted_gap <- fitted(model)
  list(model = model, coefficients = tab, joint = joint, fitted = z)
}
models <- list(
  fit_break(gaps, "standardized_gap", "Main: age/sex standardized earnings gap"),
  fit_break(gaps, "earnings_gap", "Unadjusted earnings gap"),
  fit_break(gaps, "standardized_wage_gap", "Age/sex standardized wage gap"),
  fit_break(gaps, "standardized_total_income_gap", "Age/sex standardized total income gap"),
  fit_break(gaps, "standardized_gap", "Full-year sensitivity: omit 1991 and 1992", TRUE)
)
coefs <- do.call(rbind, lapply(models, function(x) x$coefficients))
joints <- do.call(rbind, lapply(models, function(x) x$joint))
save_csv(coefs, "structural_break_coefficients.csv")
save_csv(joints, "joint_break_tests.csv")
save_csv(models[[1]]$fitted, "main_model_fitted_gaps.csv")

# Simple period summaries weight years equally, not people pooled across years.
period_data <- annual[annual$income_year != 1991, ]
period_data$period <- ifelse(period_data$income_year <= 1990, "Pre: 1987–1990",
                            "Post: 1992–2007")
period_summary <- do.call(rbind, lapply(
  split(period_data, list(period_data$period, period_data$group), drop = TRUE), function(z) {
    data.frame(period = z$period[1], group = z$group[1], years = nrow(z),
               mean_annual_earnings = mean(z$mean_earnings),
               standardized_mean_annual_earnings = mean(z$standardized_earnings),
               mean_annual_share_positive = mean(z$share_positive_earnings))
  }))
save_csv(period_summary, "pre_post_descriptive_summary.csv")

# 7. Figures (base R; no additional plotting packages) -----------------------
colors <- c("#2563A6", "#C35A2A")
draw_groups <- function(variable, ylab, name, multiplier = 1) {
  png(file.path(out_dir, name), width = 1800, height = 1100, res = 170)
  par(mar = c(7, 5, 4, 1))
  yr <- range(annual[[variable]] * multiplier, finite = TRUE)
  plot(range(annual$income_year), yr, type = "n", xlab = "Income year (survey year minus one)",
       ylab = ylab, main = "Income outcomes by work-disability status")
  abline(v = 1992, lty = 2, col = "grey45")
  for (g in 0:1) {
    z <- annual[annual$disabled == g, ]; z <- z[order(z$income_year), ]
    lines(z$income_year, z[[variable]] * multiplier, type = "o", pch = 16,
          col = colors[g + 1], lwd = 2)
  }
  legend("bottom", inset = c(0, -0.27), xpd = NA, horiz = TRUE,
         legend = c("No work-limiting disability", "Work-limiting disability"),
         col = colors, lty = 1, pch = 16, bty = "n", cex = 0.85)
  dev.off()
}
draw_groups("mean_earnings", "Mean annual earnings (2008 dollars)", "01_mean_earnings.png")
draw_groups("standardized_earnings", "Age/sex standardized earnings (2008 dollars)",
            "02_standardized_earnings.png")
draw_groups("share_positive_earnings", "Adults with positive annual earnings (%)",
            "03_positive_earnings.png", 100)
png(file.path(out_dir, "04_gap_structural_break.png"), width = 1800, height = 1100, res = 170)
par(mar = c(7, 5, 4, 1))
plot(gaps$income_year, gaps$standardized_gap, type = "o", pch = 16, col = "#2563A6",
     ylim = range(c(gaps$standardized_gap, models[[1]]$fitted$fitted_gap)),
     xlab = "Income year", ylab = "Disabled minus non-disabled earnings (2008 dollars)",
     main = "Age/sex standardized earnings gap and fitted break")
abline(v = 1992, lty = 2, col = "grey45")
for (p in 0:1) {
  z <- subset(models[[1]]$fitted, post == p)
  lines(z$income_year, z$fitted_gap, col = "#C35A2A", lwd = 3)
}
legend("bottom", inset = c(0, -0.27), xpd = NA, horiz = TRUE,
       legend = c("Observed gap", "Fitted segmented trend"),
       col = c("#2563A6", "#C35A2A"), lty = 1, bty = "n", cex = 0.85)
dev.off()

# 8. Record the run and interpretation limits --------------------------------
notes <- c(
  "David Ndungu — income analysis run",
  paste("Run time:", Sys.time()),
  paste("Codebook:", basename(ddi_path)), paste("Data:", basename(data_path)),
  "Population: civilian adults age 25–64, positive ASECWT; both disability groups.",
  "Main outcome: INCWAGE + INCBUS + INCFARM, in 2008 CPI-U dollars.",
  "Zero earnings and negative business/farm earnings are retained.",
  "Available survey years: 1986–2008; income years: 1985–2007.",
  "Disability comparison: survey 1988–2008; income 1987–2007.",
  "1986–1987 survey records contribute only to overall summaries.",
  "Main model: income years <=1990 versus >=1992; income year 1991 omitted.",
  "1992 may mix pre/post exposure; full-year sensitivity also omits 1992.",
  "Disability is measured at interview, after the income reference year.",
  "Age and sex are also interview characteristics, not prior-year measures.",
  "Standardization uses fixed combined 1988 five-year-age-band/sex weights.",
  "The 1992 education redesign does not directly enter the main model.",
  "Main model uses 20 annual gaps and only four pre-period observations.",
  "HAC lag 1 and t/F reference distributions give exploratory approximate inference.",
  "The extract lacks full survey-design/replicate-weight variables; these are not full design-based SEs.",
  "Possible confounders: recessions, CPS redesign, income topcoding and changing disability composition.",
  "A structural break is not sufficient to establish a causal ADA effect.",
  "This is an income outcome analysis, not an HDI calculation or a wage-rate model.",
  "The extract does not contain income earned in calendar 2008; that requires ASEC 2009.",
  "Only aggregate outputs are saved; raw/cleaned microdata are never exported."
)
writeLines(notes, file.path(out_dir, "run_notes.txt"))
capture.output(sessionInfo(), file = file.path(out_dir, "session_info.txt"))
print(flow)
print(period_summary, row.names = FALSE)
print(coefs[coefs$model == models[[1]]$coefficients$model[1], ], row.names = FALSE)
print(joints, row.names = FALSE)
cat("\nAggregate tables and plots saved in:", normalizePath(out_dir), "\n")
