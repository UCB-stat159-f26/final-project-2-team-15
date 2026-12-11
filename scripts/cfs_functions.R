# Functions for the Calls for Service (CFS) analysis.
# Load in a notebook with: source("../scripts/cfs_functions.R")
# Written in base R so the only extra package needed is testthat (for tests).

HIGH_PRIORITY_LEVELS <- c("Level 1", "Level 2")
CAMPUS_ZIP <- "94704"
BERKELEY_TZ <- "America/Los_Angeles"


# ---- Private helper functions (names start with a dot) ----------------------

# .standardize_columns
# Purpose: Rename the raw CFS columns to underscore-separated names and drop
#          the unnamed index column left over from the CSV export.
# Input:   df (data.frame) - raw CFS data read with check.names = FALSE, whose
#          column names contain spaces (e.g. "Call Type").
# Output:  data.frame with names such as "Call_Type" and without the index column.
.standardize_columns <- function(df) {
  nm <- names(df)
  is_index <- nm == "" | nm %in% c("X", "...1") | startsWith(nm, "Unnamed")
  df <- df[, !is_index, drop = FALSE]
  names(df) <- gsub("[ .]+", "_", trimws(names(df)))
  df
}

# .parse_cfs_datetime
# Purpose: Parse CFS timestamps such as "2021-12-30 23:58:00-08:00" into
#          date-times in Berkeley local time.
# Input:   x (character vector) - timestamps with a UTC offset.
# Output:  POSIXct vector in America/Los_Angeles; unparseable values become NA.
.parse_cfs_datetime <- function(x) {
  x <- trimws(as.character(x))
  # turn "-08:00" into "-0800" so strptime's %z can read it
  x <- sub("([+-][0-9]{2}):([0-9]{2})$", "\\1\\2", x)
  parsed <- as.POSIXct(x, format = "%Y-%m-%d %H:%M:%OS%z", tz = "UTC")
  attr(parsed, "tzone") <- BERKELEY_TZ
  parsed
}

# .standardize_priority
# Purpose: Give every call a consistent priority label.
# Input:   priority (character vector) - labels such as "Level 1", "Level 1F"
#          and blank labels ("Level ").
# Output:  character vector with spaces trimmed, "Level 1F" merged into
#          "Level 1", and blank or missing labels set to "Unknown".
.standardize_priority <- function(priority) {
  priority <- trimws(as.character(priority))
  priority[priority %in% "Level 1F"] <- "Level 1"
  priority[is.na(priority) | priority %in% c("", "Level")] <- "Unknown"
  priority
}


# ---- Public functions -------------------------------------------------------

# clean_cfs
# Purpose: Clean the raw Calls for Service data for analysis.
# Inputs:  df (data.frame) - raw CFS data as read from raw_calls_for_service.csv
#          start_year (integer) - calls before this year, including placeholder
#          dates such as 1970-01-01, are removed. Default 2015.
# Output:  data.frame with standardized column names, character Incident_Number
#          and ZIP_Code, CreateDatetime in Berkeley local time, cleaned Priority,
#          one row per Incident_Number, and added columns:
#            Date (Date)            local calendar date of the call
#            Hour (integer)         local hour, 0-23
#            Weekday (character)    e.g. "Monday"
#            High_Priority (integer) 1 if Level 1 or Level 2, otherwise 0
#            Near_Campus (logical)  TRUE if ZIP code is 94704
clean_cfs <- function(df, start_year = 2015) {
  df <- .standardize_columns(df)

  # some text columns have extra spaces at the end (e.g. "911 Call   "), so trim them
  text_cols <- intersect(c("Call_Type", "Source", "Progress", "Dispositions",
                           "Block_Address", "City"), names(df))
  for (col in text_cols) df[[col]] <- trimws(df[[col]])

  df$Incident_Number <- as.character(df$Incident_Number)
  zip <- suppressWarnings(as.integer(as.character(df$ZIP_Code)))
  df$ZIP_Code <- ifelse(is.na(zip), NA_character_, as.character(zip))
  df$CreateDatetime <- .parse_cfs_datetime(df$CreateDatetime)
  df$Priority <- .standardize_priority(df$Priority)

  year <- as.integer(format(df$CreateDatetime, "%Y", tz = BERKELEY_TZ))
  keep <- !is.na(df$CreateDatetime) & year >= start_year
  df <- df[keep, , drop = FALSE]
  df <- df[!duplicated(df$Incident_Number), , drop = FALSE]
  rownames(df) <- NULL

  lt <- as.POSIXlt(df$CreateDatetime, tz = BERKELEY_TZ)
  day_names <- c("Sunday", "Monday", "Tuesday", "Wednesday",
                 "Thursday", "Friday", "Saturday")
  df$Date <- as.Date(format(df$CreateDatetime, "%Y-%m-%d", tz = BERKELEY_TZ))
  df$Hour <- lt$hour
  df$Weekday <- day_names[lt$wday + 1]
  df$High_Priority <- as.integer(df$Priority %in% HIGH_PRIORITY_LEVELS)
  df$Near_Campus <- !is.na(df$ZIP_Code) & df$ZIP_Code == CAMPUS_ZIP

  df
}

# load_cfs
# Purpose: Read and clean the Calls for Service CSV in one step.
# Inputs:  path (character) - path to raw_calls_for_service.csv
#          start_year (integer) - passed on to clean_cfs
# Output:  cleaned data.frame produced by clean_cfs
load_cfs <- function(path, start_year = 2015) {
  raw <- read.csv(path, check.names = FALSE, stringsAsFactors = FALSE,
                  na.strings = c("", "NA"))
  clean_cfs(raw, start_year = start_year)
}

# top_call_types
# Purpose: Find the most common call types within the given priority levels.
# Inputs:  df (data.frame) - cleaned CFS data
#          priorities (character vector) - priority labels to include
#          n (integer) - number of call types to keep per priority level
# Output:  data.frame with columns Priority, Call_Type, Count and Share
#          (share of all calls in that priority level), sorted by priority and
#          then by descending count. Stops with an error if n < 1.
top_call_types <- function(df, priorities = HIGH_PRIORITY_LEVELS, n = 10) {
  if (n < 1) stop("n must be at least 1")

  sub <- df[df$Priority %in% priorities, , drop = FALSE]
  counts <- as.data.frame(table(Priority = sub$Priority, Call_Type = sub$Call_Type),
                          stringsAsFactors = FALSE)
  names(counts)[names(counts) == "Freq"] <- "Count"
  counts <- counts[counts$Count > 0, , drop = FALSE]

  totals <- tapply(counts$Count, counts$Priority, sum)
  counts$Share <- counts$Count / as.numeric(totals[counts$Priority])

  counts <- counts[order(counts$Priority, -counts$Count), , drop = FALSE]
  rank_in_priority <- ave(counts$Count, counts$Priority, FUN = seq_along)
  counts <- counts[rank_in_priority <= n, , drop = FALSE]
  rownames(counts) <- NULL
  counts
}

# priority_share
# Purpose: Share of calls at each priority level within each group.
# Inputs:  df (data.frame) - cleaned CFS data
#          group_col (character) - column to group by, e.g. "Source" or "Near_Campus"
# Output:  data.frame with a column named group_col plus one column per priority
#          level; each row sums to 1. Stops with an error if group_col is not a
#          column of df.
priority_share <- function(df, group_col) {
  if (!group_col %in% names(df)) {
    stop(paste(group_col, "is not a column of the data frame"))
  }
  tab <- prop.table(table(df[[group_col]], df$Priority), margin = 1)
  out <- as.data.frame.matrix(tab)
  out <- cbind(setNames(data.frame(rownames(out), stringsAsFactors = FALSE), group_col),
               out)
  rownames(out) <- NULL
  out
}

# add_academic_period
# Purpose: Label each call with the UC Berkeley academic period it falls in.
# Inputs:  df (data.frame) - cleaned CFS data with a Date column
#          calendar (data.frame) - columns start, end, period; one row per
#          period (e.g. "Fall semester"), start and end are inclusive dates
# Output:  df with a new character column Period. Dates not covered by any
#          calendar row are labeled "Break". Stops with an error if calendar
#          periods overlap.
add_academic_period <- function(df, calendar) {
  cal <- calendar
  cal$start <- as.Date(cal$start)
  cal$end <- as.Date(cal$end)
  cal <- cal[order(cal$start), , drop = FALSE]

  if (nrow(cal) > 1 && any(cal$start[-1] <= cal$end[-nrow(cal)])) {
    stop("Academic calendar periods must not overlap")
  }

  df$Period <- "Break"
  for (i in seq_len(nrow(cal))) {
    in_period <- df$Date >= cal$start[i] & df$Date <= cal$end[i]
    df$Period[in_period] <- as.character(cal$period[i])
  }
  df
}

# daily_counts
# Purpose: Count calls per day for each group, filling days with no calls as 0.
# Inputs:  df (data.frame) - cleaned CFS data with a Date column
#          group_col (character) - column to group by. Default "Near_Campus".
# Output:  data.frame with columns Date, group_col, Count, Weekday and Month,
#          containing every combination of date (first to last date in df)
#          and group. Weekday and Month can be used as regression controls.
daily_counts <- function(df, group_col = "Near_Campus") {
  all_dates <- seq(min(df$Date), max(df$Date), by = "day")
  groups <- unique(df[[group_col]][!is.na(df[[group_col]])])

  grid <- expand.grid(Date = all_dates, Group = groups,
                      KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  key_grid <- paste(grid$Date, grid$Group)
  key_df <- paste(df$Date, df[[group_col]])
  tab <- table(key_df)
  count_lookup <- setNames(as.integer(tab), names(tab))

  grid$Count <- unname(count_lookup[key_grid])
  grid$Count[is.na(grid$Count)] <- 0L
  names(grid)[names(grid) == "Group"] <- group_col

  day_names <- c("Sunday", "Monday", "Tuesday", "Wednesday",
                 "Thursday", "Friday", "Saturday")
  grid$Weekday <- day_names[as.POSIXlt(grid$Date)$wday + 1]
  grid$Month <- as.integer(format(grid$Date, "%m"))
  grid
}
