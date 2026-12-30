# 1. Run from repository root after installing dplyr and tibble.
source("R/scheduler.R")

# 2. Test fixed times and daylight-saving conversion.
windows <- tibble(from = c("09:00", "13:00"), to = c("09:00", "13:00"))
fixed <- generate_schedule("2027-03-27", 3, windows, tz = "Europe/London")
stopifnot(nrow(fixed) == 6, identical(fixed$time, rep(c("09:00", "13:00"), 3)))
stopifnot(format(fixed$at[1], "%H:%M", tz = "UTC") == "09:00",
          format(fixed$at[3], "%H:%M", tz = "UTC") == "08:00")

# 3. Check reproducibility and the exported calendar.
windows <- tibble(from = c("09:00", "13:00"), to = c("11:00", "15:00"))
a <- generate_schedule("2027-01-01", 3, windows, seed = 42)
b <- generate_schedule("2027-01-01", 3, windows, seed = 42)
stopifnot(identical(a, b))
file <- tempfile(fileext = ".ics")
write_ics(a, file, "Test, alert; café", "Please respond", "https://www.google.com/",
          alerts = c(0, -5, 10))
lines <- readLines(file, warn = FALSE)
stopifnot(sum(lines == "BEGIN:VEVENT") == 6, sum(lines == "BEGIN:VALARM") == 18,
          any(lines == "URL:https://www.google.com/"),
          all(nchar(lines, type = "bytes") <= 75))
unlink(file)
message("R schedule tests passed.")

# 4. Check floating time and mixed survey metadata.
floating <- generate_schedule("2027-01-01", 2,
  tibble(from = "09:00", to = "09:00"), tz = "floating") |>
  mutate(title = "Survey one", url = "https://www.google.com/", message = "",
         duration = 15, alerts = rep(list(0), n()))
other <- generate_schedule("2027-01-01", 2,
  tibble(from = "17:00", to = "17:00"), tz = "floating") |>
  mutate(title = "Survey two", url = "https://example.org/", message = "",
         duration = 10, alerts = rep(list(c(0, 5)), n()))
file <- tempfile(fileext = ".ics")
write_ics(bind_rows(floating, other), file)
lines <- readLines(file, warn = FALSE)
stopifnot(sum(lines == "BEGIN:VEVENT") == 4, sum(lines == "BEGIN:VALARM") == 6,
          all(!grepl("Z$", grep("^DTSTART:", lines, value = TRUE))),
          any(lines == "URL:https://example.org/"))
unlink(file)

# 5. Optional alarms: an empty numeric vector emits events without VALARM.
file <- tempfile(fileext = ".ics")
write_ics(fixed, file, title = "No alerts", alerts = numeric(0))
lines <- readLines(file, warn = FALSE)
stopifnot(sum(lines == "BEGIN:VEVENT") == 6, !any(lines == "BEGIN:VALARM"))
unlink(file)
