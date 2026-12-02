library(tidyr)
library(dplyr)
library(ggplot2)
install.packages("ipumsr")
library(ipumsr)

# test 
# hello santiago
library(tidyverse)

ddi <- read_ipums_ddi("healthcodebook.xml")
data <- read_ipums_micro(ddi, data_file = "ADA_health.dat")

ipums_var_info(data)

view(data)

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
