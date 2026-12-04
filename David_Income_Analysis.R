# David Ndungu - Income analysis for the ADA project
# Open the group's R project before running this script.
# Install once: install.packages(c("ipumsr", "dplyr", "ggplot2", "sandwich"))
library(ipumsr)
library(dplyr)
library(ggplot2)
library(sandwich)

# 1. Read the CPS data. Keep the data file on your own computer.
ddi_path <- Sys.getenv("ADA_CPS_DDI", "davidcodebook.xml")
data_path <- Sys.getenv("ADA_CPS_DATA", "data/raw/cps_00001.dat.gz")
if (!file.exists(data_path)) data_path <- sub(".gz$", "", data_path)
if (!file.exists(ddi_path) || !file.exists(data_path)) {
  stop("Check the file locations in Income_README.md before running the script.")
}
ddi <- read_ipums_ddi(ddi_path)
cps <- read_ipums_micro(ddi, data_file = data_path, verbose = FALSE,
  vars = c("YEAR", "AGE", "SEX", "ASECFLAG", "ASECWT", "DISABWRK",
           "INCWAGE", "INCBUS", "INCFARM", "EMPSTAT"))
cps <- as.data.frame(lapply(cps, as.numeric))

# 2. Clean earnings and identify the two groups.
# Keep zero earnings and business losses. Missing amounts are not zeros.
clean_income <- function(x) replace(x, x %in% c(99999998, 99999999), NA_real_)
analysis <- cps |>
  mutate(across(c(INCWAGE, INCBUS, INCFARM), clean_income),
         income_year = YEAR - 1,
         earnings = INCWAGE + INCBUS + INCFARM,
         disabled = case_when(DISABWRK == 1 ~ 0, DISABWRK == 2 ~ 1),
         age_band = cut(AGE, breaks = seq(24, 64, 5))) |>
  filter(ASECFLAG == 1, YEAR >= 1988, YEAR <= 2008, AGE >= 25, AGE <= 64,
         SEX %in% c(1, 2), EMPSTAT != 0, EMPSTAT != 1, ASECWT > 0,
         !is.na(disabled), !is.na(earnings))
rm(cps)

# 3. Convert earnings to 2008 dollars using the income year.
# BLS annual CPI-U, US city average, all items (source in Income_README.md).
# The 1986-1987 surveys have no DISABWRK, so comparisons start in 1988.
cpi <- data.frame(income_year = 1987:2008,
  cpi_u = c(113.6, 118.3, 124.0, 130.7, 136.2, 140.3, 144.5, 148.2,
            152.4, 156.9, 160.5, 163.0, 166.6, 172.2, 177.1, 179.9,
            184.0, 188.9, 195.3, 201.6, 207.342, 215.303))
analysis <- analysis |>
  left_join(cpi, by = "income_year") |>
  mutate(real_earnings = earnings * 215.303 / cpi_u)
stopifnot(!anyNA(analysis$real_earnings))

# 4. Give each year and group the same age and sex composition.
# The reference is the combined 1988 population in 16 age/sex groups.
reference <- analysis |>
  filter(YEAR == 1988) |>
  group_by(age_band, SEX) |>
  summarise(population = sum(ASECWT), .groups = "drop") |>
  mutate(share = population / sum(population))
annual <- analysis |>
  group_by(income_year, disabled, age_band, SEX) |>
  summarise(cell_mean = weighted.mean(real_earnings, ASECWT), .groups = "drop") |>
  left_join(select(reference, age_band, SEX, share), by = c("age_band", "SEX")) |>
  group_by(income_year, disabled) |>
  summarise(mean_earnings = sum(cell_mean * share), cells = n(), .groups = "drop")
stopifnot(all(annual$cells == 16), nrow(annual) == 42)
annual <- annual |>
  mutate(group = if_else(disabled == 1, "Work-limiting disability",
                         "No work-limiting disability"))
gaps <- annual |>
  group_by(income_year) |>
  summarise(gap = mean_earnings[disabled == 1] - mean_earnings[disabled == 0],
            .groups = "drop")

# 5. Test for a change in the gap's level and trend around 1992.
# Main model: omit income year 1991. The check also omits 1992.
# HAC errors allow correlation across observations in the short annual series.
# These are approximate errors, not full CPS survey-design standard errors.
fit_break <- function(omit_1992 = FALSE) {
  z <- gaps |> filter(income_year != 1991)
  if (omit_1992) z <- z |> filter(income_year != 1992)
  z <- z |> mutate(t = income_year - 1992, post = as.integer(income_year >= 1992))
  model <- lm(gap ~ t + post + t:post, data = z)
  V <- NeweyWest(model, lag = 1, prewhite = FALSE, adjust = TRUE)
  terms <- c("post", "t:post")
  b <- coef(model)[terms]; se <- sqrt(diag(V))[terms]; df <- df.residual(model)
  F_test <- as.numeric(t(b) %*% solve(V[terms, terms], b) / 2)
  table <- data.frame(
    model = if (omit_1992) "Check: omit 1991 and 1992" else "Main: omit 1991",
    result = c("Level change at 1992", "Change in annual trend", "Joint break test"),
    units = c("2008 dollars", "2008 dollars per year", "F statistic"),
    estimate = c(b, F_test), std_error = c(se, NA),
    ci_low = c(b - qt(.975, df) * se, NA),
    ci_high = c(b + qt(.975, df) * se, NA),
    p_value = c(2 * pt(-abs(b / se), df), pf(F_test, 2, df, lower.tail = FALSE)))
  list(table = table, fitted = mutate(z, fitted_gap = fitted(model)))
}
main <- fit_break()
check <- fit_break(omit_1992 = TRUE)
results <- bind_rows(main$table, check$table)

# 6. Draw two figures. Shading shows periods, not confidence intervals.
colours <- c("No work-limiting disability" = "#2166AC",
             "Work-limiting disability" = "#B35806",
             "Observed gap" = "#2166AC", "Fitted trend" = "#B35806")
periods <- data.frame(start = c(1990.5, 1992), end = c(1991.5, 2007.5),
                     period = c("1991: omitted from model", "1992 onward"))
base_plot <- function() {
  ggplot() +
    geom_rect(data = periods, aes(xmin = start, xmax = end, fill = period),
              ymin = -Inf, ymax = Inf, colour = NA) +
    geom_vline(xintercept = 1992, linetype = "dashed", colour = "grey40") +
    scale_fill_manual(values = c("1991: omitted from model" = "#FFF2CC",
                                 "1992 onward" = "#EDF3F8"), name = NULL) +
    scale_colour_manual(values = colours, name = NULL) +
    scale_x_continuous(breaks = c(1987, 1990, 1992, 1995, 2000, 2005, 2007),
                       limits = c(1986.5, 2007.5), expand = c(0, 0)) +
    scale_y_continuous(labels = function(x) format(round(x), big.mark = ",", trim = TRUE)) +
    guides(colour = guide_legend(order = 1, nrow = 1),
           fill = guide_legend(order = 2, nrow = 1)) +
    theme_minimal(base_size = 12) +
    theme(legend.position = "bottom", legend.box = "vertical",
          panel.grid.minor = element_blank(), plot.title = element_text(face = "bold"),
          plot.caption = element_text(hjust = 0), plot.margin = margin(12, 18, 12, 12))
}
figure1 <- base_plot() +
  geom_line(data = annual, aes(income_year, mean_earnings, colour = group), linewidth = .9) +
  geom_point(data = annual, aes(income_year, mean_earnings, colour = group), size = 1.8) +
  labs(title = "Figure 1. Annual earnings by work-disability status",
       subtitle = "Adults aged 25-64; adjusted to the 1988 age and sex composition",
       x = "Income year", y = "Mean annual earnings (2008 US dollars)",
       caption = "Source: IPUMS CPS ASEC. Income year is survey year minus one.\nThe dashed line marks 1992. Shading identifies the periods shown in the key.")
figure2 <- base_plot() +
  geom_line(data = gaps, aes(income_year, gap, colour = "Observed gap"), linewidth = .7) +
  geom_point(data = gaps, aes(income_year, gap, colour = "Observed gap"), size = 1.8) +
  geom_line(data = main$fitted,
            aes(income_year, fitted_gap, colour = "Fitted trend", group = post), linewidth = 1) +
  labs(title = "Figure 2. Earnings gap around the 1992 break",
       subtitle = "Work-limiting disability minus no work-limiting disability",
       x = "Income year", y = "Difference in mean earnings (2008 US dollars)",
       caption = "Source: IPUMS CPS ASEC. Age and sex adjusted. Negative values mean lower earnings in the disability group.\nThe fitted trends omit 1991. Shading marks periods, not statistical uncertainty.")

# 7. Save only the figures and results table needed for this part of the project.
out_dir <- "outputs/income"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
ggsave(file.path(out_dir, "figure_1_earnings.svg"), figure1,
       device = grDevices::svg, width = 10.5, height = 7)
ggsave(file.path(out_dir, "figure_2_earnings_gap.svg"), figure2,
       device = grDevices::svg, width = 10.5, height = 7)
write.csv(results, file.path(out_dir, "income_results.csv"), row.names = FALSE)
cat("Person-year records in the income analysis:", nrow(analysis), "\n")
print(results, row.names = FALSE)
if (interactive()) {
  print(figure1); print(figure2)
}
