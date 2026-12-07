library(tidyr)
library(dplyr)
library(ggplot2)
#install.packages("ipumsr")
library(ipumsr)
#install.packages("strucchange")
library(strucchange)

# test 
# hello santiago
library(tidyverse)

ddi <- read_ipums_ddi("healthcodebook.xml")
data <- read_ipums_micro(ddi, data_file = "ADA_health.dat")

ipums_var_info(data)

#view(data)

# LATOTAL and LANY are both disability variables -- must combine them into one
# Different variables comes out of a redesign to the survey in 1997
# this will create one single 'disabled' variable if there were limitation at any point in the sample
# and dummy variables to account for the pre and post-survey redesign name change

data <- data |>
  mutate(
    disabled = case_when(
      YEAR <= 1996 & LATOTAL %in% 1:3 ~ 1,
      YEAR <= 1996 & LATOTAL == 5 ~ 0,
      YEAR >= 1997 & LANY == 10 ~ 1,
      YEAR >= 1997 & LANY %in% c(20, 21) ~ 0,
      TRUE ~ NA_real_
    ),
    post_ADA = as.integer(YEAR >= 1992),
    redesign = as.integer(YEAR >= 1997)
  )
table(data$YEAR, data$disabled, useNA = "ifany")


# weighted share of disabled responses
data |>
  filter(!is.na(disabled)) |>
  group_by(YEAR) |>
  summarize(share_disabled = weighted.mean(disabled, PERWEIGHT)) |>
  print(n = 23)

#install.packages("haven")
library(haven)

analysis <- data |>
  zap_labels() |>
  filter(
    MORTELIG == 1,
    !is.na(disabled),
    YEAR != 1991,
    MORTWT > 0
  ) |>
  select(YEAR, STRATA, PSU, MORTWT, AGE, SEX, RACEA, HISPETH, EDUCREC1, disabled, post_ADA, 
         redesign, MORTSTAT, MORTDODY)

# create age groups and controls for demo variables
analysis <- analysis |>
  mutate(
    age_c = pmin(AGE, 85),
    age_group = cut(age_c, breaks = c(17, 24, 34, 44, 54, 64, 74, 85),
                    labels = c("18-24", "25-34", "35-44", "45-54", "55-64", "65-74", "75+")),
    female = as.integer(SEX == 2),
    race = case_when(
      RACEA == 100 ~ "White",
      RACEA == 200 ~ "Black",
      RACEA >= 900 ~ NA_character_,
      TRUE ~ "Other"
    ),
    hispanic = case_when(
      HISPETH == 10 ~ 0,
      HISPETH %in% 20:70 ~ 1,
      TRUE ~ NA_real_
    )
  )

# 
analysis <- analysis |>
  mutate(
    MORTDODY = na_if(MORTDODY, 9999),
    died_10yr = as.integer(MORTSTAT == 1 & !is.na(MORTDODY) & MORTDODY <= YEAR + 10)
  )

# time variable for pre and post break, and fully cleaned dataset for use
analysis <- analysis |>
  mutate(t = YEAR - 1992)

# next step is to account for sample characteristics, since NHIS sample is a multi-stage
# sample we want to keep standard errors and weights correct
# psu = primary sampling unit
# using the cleaned data

#install.packages("survey")
library(survey)
options(survey.lonely.psu = "adjust")
des <- svydesign(ids = ~PSU, strata = ~interaction(YEAR, STRATA),
                 weights = ~MORTWT, nest = TRUE, data = analysis)

des_wa <- subset(des, age_c <= 64)
m_gaps <- svyglm(died_10yr ~ factor(YEAR) + factor(YEAR):disabled + age_group + female + race + hispanic,
                 design = des_wa)
cf <- coef(summary(m_gaps))
rows <- grep(":disabled", rownames(cf))
gaps <- data.frame(
  YEAR = as.numeric(sub("factor\\(YEAR\\)(\\d{4}):disabled", "\\1", rownames(cf)[rows])),
  gap = cf[rows, "Estimate"],
  se = cf[rows, "Std. Error"]
)
gaps


# main structural break model

m_break <- svyglm(died_10yr ~ disabled * post_ADA * t + redesign + disabled:redesign + age_group + female +
                    race + hispanic,
                  design = des_wa)

# summary statistics for regression
summary(m_break)

# joint test for both ADA terms
regTermTest(m_break, ~disabled:post_ADA + disabled:post_ADA:t)

# Chow test
gaps <- gaps |> arrange(YEAR) |> mutate(t = YEAR - 1992)
gaps_old <- filter(gaps, YEAR <= 1996)
sctest(gap ~ t, data = gaps_old, type = "Chow", point = 5)

# sup-F test
fs <- Fstats(gap ~ t, data = gaps, from = 0.15)
sctest(fs)
gaps$YEAR[breakpoints(fs)$breakpoints]


# robustness checks
# changing mortality window from 10 years to 5 years to account for pre-ADA respondents windows' overlapping with the ADA
# and including all adults, whether impacted by ADA or not
des <- update(des, died_5yr = as.integer(MORTSTAT == 1 & !is.na(MORTDODY) & MORTDODY <= YEAR + 5))
des_wa <- subset(des, age_c <= 64)

run_break <- function(outcome, design, extra = "") {
  f <- as.formula(paste(outcome,
                        "~ disabled * post_ADA * t + redesign + disabled:redesign +",
                        "age_group + female + race + hispanic", extra))
  m <- svyglm(f, design = design)
  jt <- regTermTest(m, ~disabled:post_ADA + disabled:post_ADA:t)
  keep <- c("disabled", "disabled:post_ADA", "disabled:post_ADA:t", "disabled:redesign")
  cf <- coef(summary(m))[keep, c("Estimate", "Std. Error", "Pr(>|t|)")]
  
  list(model = m,
       coefs = round(cf, 4),
       joint_F = round(as.numeric(jt$Ftest), 3),
       joint_p = round(as.numeric(jt$p), 3))
}

r_5yr <- run_break("died_5yr", des_wa)
r_all <- run_break("died_10yr", des)

r_5yr$coefs;  r_5yr$joint_F;  r_5yr$joint_p
r_all$coefs;  r_all$joint_F;  r_all$joint_p

# education check
des <- update(des,
              educ = case_when(
                EDUCREC1 %in% 1:12 ~ "Less than HS",
              EDUCREC1 == 13 ~ "HS",
              EDUCREC1 == 14 ~ "Some college",
              EDUCREC1 %in% 15:16 ~ "BA+",
              TRUE ~ NA_character_
              ))
des_25 <- subset(des, age_c >= 25 & age_c <= 64)
r_noeduc <- run_break("died_10yr", des_25)
r_educ <- run_break("died_10yr", des_25, extra = "+ educ")

r_noeduc$coefs; r_noeduc$joint_F; r_noeduc$joint_p
r_educ$coefs;   r_educ$joint_F;   r_educ$joint_p


# visual of mortality gap over time
b <- coef(m_break)

fit <- tibble(YEAR = c(1986:1990, 1992:2008)) |>
  mutate(t = YEAR - 1992,
         post = as.integer(YEAR >= 1992),
         redesign = as.integer(YEAR >= 1997),
         segment = case_when(YEAR < 1992 ~ "pre",
                             YEAR < 1997 ~ "post_old",
                             TRUE ~ "post_new"),
         fitted = b["disabled"] + b["disabled:t"] * t +
           post * (b["disabled:post_ADA"] + b["disabled:post_ADA:t"] * t) +
           redesign * b["disabled:redesign"])

ggplot(gaps, aes(YEAR, gap * 100)) +
  geom_errorbar(aes(ymin = (gap - 1.96 * se) * 100, ymax = (gap + 1.96 * se) * 100),
                width = 0.3, colour = "grey60") +
  geom_point() +
  geom_line(data = fit, aes(YEAR, fitted * 100, group = segment), colour = "steelblue") +
  geom_vline(xintercept = 1991.5, linetype = "dashed") +
  geom_vline(xintercept = 1996.5, linetype = "dotted", colour = "grey40") +
  annotate("text", x = 1991.7, y = 12, label = "ADA Title I", hjust = 0) +
  annotate("text", x = 1996.7, y = 12, label = "NHIS redesign", hjust = 0) +
  labs(x = NULL, y = "Mortality gap (percentage points)",
       title = "Age-adjusted 10-year mortality gap",
       subtitle = "disabled vs. non-disabled adults 18–64",
       caption = "Source: IPUMS NHIS linked mortality files. Bars show 95% CIs.") +
  theme_minimal()

# visual of disability prevalence over time
events <- tibble(
  year  = c(1992, 1997),
  event = c("ADA Title I takes effect", "NHIS survey redesign")
)
data |>
  filter(!is.na(disabled)) |>
  group_by(YEAR) |>
  summarize(share = weighted.mean(disabled, PERWEIGHT)) |>
  ggplot(aes(YEAR, share)) +
  geom_line() +
  geom_point() +
  geom_vline(data = events, aes(xintercept = year, linetype = event, color = event)) +
  scale_linetype_manual(values = c("dashed", "dotted")) +
  scale_color_manual(values = c("black", "grey40")) +
  scale_y_continuous(labels = scales::percent) +
  labs(x = NULL, y = "Share reporting an activity limitation",
       linetype = NULL, color = NULL,
       title = "Disability prevalence over time",
       caption = "Source: IPUMS NHIS, weighted by PERWEIGHT") +
  theme_minimal() +
  theme(legend.position = "bottom") +
  theme(legend.key.spacing.y = unit(10, "pt")) +
  guides(linetype = guide_legend(byrow = TRUE),
         color = guide_legend(byrow = TRUE))
