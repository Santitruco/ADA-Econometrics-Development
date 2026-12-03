#Santiago Code
#Income & Education
# install.packages(c("ipumsr", "dplyr", "ggplot2", "matrixStats"))
library(ipumsr)
library(dplyr)
library(ggplot2)

proj_dir <- "/Users/santitruco/Desktop/Data science Proj Data/Earnings and Educ"

# Check what is actually in the folder before reading
list.files(proj_dir)

ddi <- read_ipums_ddi(file.path(proj_dir, "cps_00001.xml"))
cps <- read_ipums_micro(ddi, data_file = file.path(proj_dir, "cps_00001.dat"))

#Chow test 


# Endogenous ADA structural break would be relevant in case the chow test is unsuccessful.

