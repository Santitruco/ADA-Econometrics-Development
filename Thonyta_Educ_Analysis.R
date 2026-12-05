# Education analysis: did the education gap between adults with and without a
# work-limiting disability change around the ADA (1992)?
# Author: Thonyta Chhay
# Data: IPUMS CPS ASEC extract (cps_00001). Do NOT upload the data to GitHub.
#
# Run this script one section at a time and read the output after each section.

# install.packages(c("ipumsr", "dplyr", "tidyr", "ggplot2", "sandwich", "haven"))
library(ipumsr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(sandwich)
library(haven)

# ---------------------------------------------------------------------------
# 1. LOAD DATA
# ---------------------------------------------------------------------------
ddi <- read_ipums_ddi("~/DS FINAL PROJECT/cps_00001.xml")
cps <- read_ipums_micro(ddi)

# Quick look (reading the codes is the most important step)
dim(cps)
ipums_val_labels(cps$EDUC)       # check: is 73 = high school diploma? 111 = bachelor's?
ipums_val_labels(cps$DISABWRK)   # check: is 1 = no work disability, 2 = work disability?

# ---------------------------------------------------------------------------
# 2. BUILD THE ANALYSIS SAMPLE
# ---------------------------------------------------------------------------
# Adults 25-34, survey years 1988-2008 (DISABWRK starts in 1988).
# Education is measured at the time of the survey, so YEAR is used directly
# (unlike income, which refers to the previous calendar year).
# EDUC codes (IPUMS CPS): 73 = high school diploma or equivalent,
# 111 = bachelor's degree. VERIFY these against ipums_val_labels() above.

edu <- cps |>
  zap_labels() |>
  filter(
    YEAR >= 1988, YEAR <= 2008,
    AGE >= 25, AGE <= 34,
    DISABWRK %in% c(1, 2),          # drop NIU / missing disability status
    EDUC > 1, EDUC < 999            # drop NIU / missing education
  ) |>
  mutate(
    disabled = as.integer(DISABWRK == 2),
    female   = as.integer(SEX == 2),
    ageband  = if_else(AGE <= 29, "25-29", "30-34"),
    cell     = paste(female, ageband),
    hs = as.integer(EDUC >= 72),     # completed 12th grade (diploma or unclear)
    ba = as.integer(EDUC >= 110)     # completed 4+ years of college
  )

# Sanity checks
table(edu$YEAR, edu$disabled)       # people per year and group (disabled group is small)
edu |> count(EDUC) |> print(n = Inf)

# ---------------------------------------------------------------------------
# 3. YEARLY ATTAINMENT BY GROUP, ADJUSTED FOR SEX AND AGE BAND
# ---------------------------------------------------------------------------
# Same idea as the income analysis: give every year and group the combined
# 1988 sex and age-band composition, so composition changes do not drive the gap.

std <- edu |>
  filter(YEAR == 1988) |>
  group_by(cell) |>
  summarize(w = sum(ASECWT), .groups = "drop") |>
  mutate(share = w / sum(w)) |>
  select(cell, share)

cell_means <- edu |>
  group_by(YEAR, disabled, cell) |>
  summarize(
    hs = weighted.mean(hs, ASECWT),
    ba = weighted.mean(ba, ASECWT),
    n  = n(),
    .groups = "drop"
  ) |>
  left_join(std, by = "cell")

series <- cell_means |>
  group_by(YEAR, disabled) |>
  summarize(
    hs = 100 * sum(hs * share),     # percent with at least HS diploma
    ba = 100 * sum(ba * share),     # percent with bachelor's or higher
    n  = sum(n),
    .groups = "drop"
  )

series_wide <- series |>
  pivot_wider(names_from = disabled, values_from = c(hs, ba, n)) |>
  mutate(
    gap_hs = hs_1 - hs_0,   # disabled minus non-disabled, percentage points
    gap_ba = ba_1 - ba_0
  )

print(series_wide, n = Inf)

# ---------------------------------------------------------------------------
# 4. STRUCTURAL BREAK MODEL AT 1992
# ---------------------------------------------------------------------------
# gap = a + b*t + c*post + d*(post*t), with t = YEAR - 1992
#   c = immediate change (level) in the gap at 1992
#   d = change in the yearly trend of the gap
# 1991 is omitted as the transition year (matches the proposal and income work).
# Newey-West standard errors (lag 1), as in the income analysis.
# CAUTION: only three pre-period years (1988-1990), so results are fragile.

fit_break <- function(d, outcome, drop_years = 1991) {
  d <- d |>
    filter(!YEAR %in% drop_years) |>
    mutate(t = YEAR - 1992, post = as.integer(YEAR >= 1992))
  m <- lm(reformulate(c("t", "post", "post:t"), response = outcome), data = d)
  
  V  <- NeweyWest(m, lag = 1, prewhite = FALSE, adjust = TRUE)
  b  <- coef(m)
  se <- sqrt(diag(V))
  df <- nobs(m) - length(b)
  tt <- b / se
  p  <- 2 * pt(abs(tt), df, lower.tail = FALSE)
  
  # Joint test: level change and trend change both zero
  idx <- c("post", "t:post")
  R   <- diag(length(b))[match(idx, names(b)), , drop = FALSE]
  Fst <- as.numeric(t(R %*% b) %*% solve(R %*% V %*% t(R)) %*% (R %*% b)) / 2
  pF  <- pf(Fst, 2, df, lower.tail = FALSE)
  
  tab <- tibble(
    outcome  = outcome,
    omitted  = paste(drop_years, collapse = ", "),
    result   = c("Level change at 1992", "Change in annual trend", "Joint break test (F)"),
    estimate = c(b["post"], b["t:post"], Fst),
    std_error = c(se["post"], se["t:post"], NA),
    ci_low   = c(b["post"] - qt(.975, df) * se["post"],
                 b["t:post"] - qt(.975, df) * se["t:post"], NA),
    ci_high  = c(b["post"] + qt(.975, df) * se["post"],
                 b["t:post"] + qt(.975, df) * se["t:post"], NA),
    p_value  = c(p["post"], p["t:post"], pF)
  )
  list(model = m, table = tab, data = d)
}

hs_main  <- fit_break(series_wide, "gap_hs", 1991)
hs_check <- fit_break(series_wide, "gap_hs", c(1991, 1992))
ba_main  <- fit_break(series_wide, "gap_ba", 1991)
ba_check <- fit_break(series_wide, "gap_ba", c(1991, 1992))

results <- bind_rows(hs_main$table, hs_check$table, ba_main$table, ba_check$table)
print(results, width = Inf)

# ---------------------------------------------------------------------------
# 5. FIGURES AND TABLE
# ---------------------------------------------------------------------------
dir.create("outputs/T_education", recursive = TRUE, showWarnings = FALSE)

# Figure 1: attainment by group (high school diploma)
fig1 <- series |>
  mutate(group = if_else(disabled == 1, "Work-limiting disability", "No work-limiting disability")) |>
  ggplot(aes(YEAR, hs, color = group)) +
  geom_line(linewidth = 1) + geom_point() +
  geom_vline(xintercept = 1992, linetype = "dashed") +
  labs(title = "High school completion, adults 25-34",
       x = "Survey year", y = "Percent with at least a high school diploma", color = NULL) +
  theme_minimal() + theme(legend.position = "bottom")

# Figure 2: gap and fitted break lines (high school diploma)
d <- hs_main$data
d$fit <- fitted(hs_main$model)
fig2 <- ggplot(d, aes(YEAR, gap_hs)) +
  geom_point() +
  geom_line(aes(y = fit, group = post)) +
  geom_vline(xintercept = 1992, linetype = "dashed") +
  labs(title = "Disability gap in high school completion",
       x = "Survey year", y = "Gap in percentage points (disabled minus non-disabled)") +
  theme_minimal()

ggsave("outputs/T_education/figure_1_hs_by_group.png", fig1, width = 8, height = 5, dpi = 300)
ggsave("outputs/T_education/figure_2_hs_gap.png", fig2, width = 8, height = 5, dpi = 300)
write.csv(results, "outputs/T_education/education_results.csv", row.names = FALSE)
write.csv(series_wide, "outputs/T_education/education_series.csv", row.names = FALSE)
