# Tests for the functions in scripts/cfs_functions.R
# Run from the main project folder:
#   Rscript -e 'testthat::test_file("tests/test_cfs_functions.R")'

library(testthat)

# load our functions (works from the main folder or from tests/)
if (file.exists("scripts/cfs_functions.R")) {
  source("scripts/cfs_functions.R")
} else {
  source("../scripts/cfs_functions.R")
}

# A tiny fake dataset that looks like raw_calls_for_service.csv.
# It has one duplicate incident (2021-3) and one bad 1970 date (2021-4),
# so after cleaning we should have 4 rows left.
fake <- data.frame(
  idx = 1:6,
  `Incident Number` = c("2021-1", "2021-2", "2021-3", "2021-3", "2021-4", "2021-5"),
  CreateDatetime = c("2021-12-30 23:58:00-08:00",
                     "2021-12-30 10:40:47-08:00",
                     "2021-12-31 02:00:00-08:00",
                     "2021-12-31 02:00:00-08:00",
                     "1970-01-01 00:00:00+00:00",
                     "2022-01-01 12:00:00-08:00"),
  `Call Type` = c("CFS 415 - Disturbance", "CFS 1033A - Audible Alarm",
                  "CFS 242 - Battery", "CFS 242 - Battery",
                  "CFS 484 - Theft", "CFS 415 - Disturbance"),
  Source = c("911 Call   ", "Telephone", "911 Call", "911 Call", "Telephone", "Telephone"),
  Priority = c("Level 2", "Level 3", "Level 1F", "Level 1F", "Level 2", "Level "),
  `ZIP Code` = c(94704, 94707, 94704, 94704, 94702, NA),
  check.names = FALSE, stringsAsFactors = FALSE
)
names(fake)[1] <- ""   # the real CSV has an unnamed first column

clean <- clean_cfs(fake)
row1 <- clean[clean$Incident_Number == "2021-1", ]


test_that("clean_cfs drops bad rows and fixes column names", {
  expect_equal(nrow(clean), 4)
  expect_true("Call_Type" %in% names(clean))
  expect_false("" %in% names(clean))
  # "911 Call   " in the fake data should lose its extra spaces
  expect_setequal(clean$Source, c("911 Call", "Telephone"))
})

test_that("clean_cfs fixes priority labels", {
  # "Level 1F" should become "Level 1", and "Level " should become "Unknown"
  expect_setequal(clean$Priority, c("Level 1", "Level 2", "Level 3", "Unknown"))
  expect_equal(sum(clean$High_Priority), 2)
})

test_that("clean_cfs gets the local time and campus flag right", {
  expect_equal(row1$Hour, 23)
  expect_equal(row1$Weekday, "Thursday")
  expect_equal(row1$Date, as.Date("2021-12-30"))
  expect_true(row1$Near_Campus)
})

test_that("top_call_types finds the most common call type", {
  result <- top_call_types(clean, priorities = c("Level 1", "Level 2"), n = 1)
  expect_equal(nrow(result), 2)
  expect_error(top_call_types(clean, n = 0))
})

test_that("priority_share gives shares that add up to 1", {
  shares <- priority_share(clean, "Source")
  totals <- rowSums(shares[, names(shares) != "Source"])
  expect_equal(unname(totals), c(1, 1))
  expect_error(priority_share(clean, "not_a_column"))
})

test_that("add_academic_period labels semester days and break days", {
  calendar <- data.frame(start = "2021-12-30", end = "2021-12-30", period = "Fall")
  labeled <- add_academic_period(clean, calendar)
  expect_equal(sum(labeled$Period == "Fall"), 2)    # two calls on Dec 30
  expect_equal(sum(labeled$Period == "Break"), 2)
})

test_that("daily_counts includes days with zero calls", {
  counts <- daily_counts(clean, "Near_Campus")
  expect_equal(nrow(counts), 6)                 # 3 days x 2 groups
  expect_equal(sum(counts$Count), nrow(clean))
  expect_true(0 %in% counts$Count)
})
