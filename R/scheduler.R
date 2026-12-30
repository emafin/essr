# 1. Load the packages used for a simple, tidy schedule table.
library(dplyr)
library(tibble)

# 2. Convert HH:MM to minutes since midnight.
minutes_since_midnight <- function(x) {
  if (any(!grepl("^([01][0-9]|2[0-3]):[0-5][0-9]$", x))) {
    stop("Please enter times in HH:MM format.")
  }
  as.integer(substr(x, 1, 2)) * 60L + as.integer(substr(x, 4, 5))
}

# 3. Generate one fixed or semi-random time per daily window.
generate_schedule <- function(start, days, windows, tz = "floating",
                              seed = NULL) {
  if (!tz %in% c("floating", "UTC", OlsonNames()) || !is.finite(days) || days < 1 ||
      days > 365 || days != as.integer(days)) stop("Invalid date range or time zone.")
  if (!is.null(seed)) set.seed(seed)
  # Floating schedules use UTC only as an internal wall-clock placeholder.
  parse_tz <- if (tz == "floating") "UTC" else tz
  windows <- windows |>
    mutate(from = minutes_since_midnight(from),
           to = minutes_since_midnight(to)) |>
    arrange(from)
  if (nrow(windows) < 1 || nrow(windows) > 24 ||
      any(windows$to < windows$from) ||
      any(windows$from[-1] <= head(windows$to, -1))) {
    stop("Use distinct, non-overlapping windows within each day.")
  }
  dates <- seq(as.Date(start), by = "day", length.out = days)
  if (anyNA(dates)) stop("Invalid start date.")
  results <- vector("list", length(dates))
  for (i in seq_along(dates)) {
    sampled <- windows$from + floor(runif(nrow(windows)) *
      (windows$to - windows$from + 1))
    time <- sprintf("%02d:%02d", sampled %/% 60, sampled %% 60)
    local <- paste(dates[i], time)
    at <- as.POSIXct(local, format = "%Y-%m-%d %H:%M", tz = parse_tz)
    if (anyNA(at) || any(format(at, "%Y-%m-%d %H:%M", tz = parse_tz) != local)) {
      stop("A selected time is invalid due to daylight saving. Use daytime windows.")
    }
    results[[i]] <- tibble(date = as.character(dates[i]), time = time, at = at, time_zone = tz)
  }
  bind_rows(results)
}

# 4. Escape iCalendar text characters.
ics_escape <- function(x) {
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  x <- gsub("\r\n", "\\n", x, fixed = TRUE)
  x <- gsub("\r", "\\n", x, fixed = TRUE)
  x <- gsub("\n", "\\n", x, fixed = TRUE)
  x <- gsub(",", "\\,", x, fixed = TRUE)
  gsub(";", "\\;", x, fixed = TRUE)
}

# 5. Fold UTF-8 content lines at 75 octets, preserving characters.
fold_ics_line <- function(line) {
  chars <- strsplit(enc2utf8(line), "", fixed = TRUE)[[1]]
  out <- character()
  current <- ""
  for (ch in chars) {
    if (nchar(paste0(current, ch), type = "bytes") > 75) {
      out <- c(out, current)
      current <- " "
    }
    current <- paste0(current, ch)
  }
  paste(c(out, current), collapse = "
")
}

# 6. Encode one or more surveys in a single calendar file.
write_ics <- function(schedule, file, title = "EMA assessment", message = "", url = "",
                      duration = 30, alerts = 0, project = "essr") {
  if (!nrow(schedule)) stop("No scheduled events.")
  utc_stamp <- function(x) format(x, "%Y%m%dT%H%M%SZ", tz = "UTC")
  now <- utc_stamp(Sys.time())
  nonce <- paste0(now, "-", paste(sample(c(letters, 0:9), 16, TRUE), collapse = ""))
  lines <- c("BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//essr//EN",
             "CALSCALE:GREGORIAN", "METHOD:PUBLISH", paste0("X-WR-CALNAME:", ics_escape(project)))
  # 7. Use per-event survey settings when supplied; otherwise use function arguments.
  for (i in seq_len(nrow(schedule))) {
    event_title <- if ("title" %in% names(schedule)) schedule$title[i] else title
    event_message <- if ("message" %in% names(schedule)) schedule$message[i] else message
    event_url <- if ("url" %in% names(schedule)) schedule$url[i] else url
    event_duration <- if ("duration" %in% names(schedule)) schedule$duration[i] else duration
    event_alerts <- if ("alerts" %in% names(schedule)) schedule$alerts[[i]] else alerts
    floating <- "time_zone" %in% names(schedule) && schedule$time_zone[i] == "floating"
    event_stamp <- function(x) if (floating) sub("Z$", "", utc_stamp(x)) else utc_stamp(x)
    if (!nzchar(event_title) || !is.finite(event_duration) ||
        event_duration < 1 || event_duration > 120 ||
        length(event_alerts) > 5 ||
        any(!is.finite(event_alerts) | event_alerts != as.integer(event_alerts) | abs(event_alerts) > 1440)) {
      stop("Invalid event settings or alerts.")
    }
    if (nzchar(event_url) && (!grepl("^https?://[^[:space:]]+$", event_url) ||
                              grepl("[\r\n]", event_url))) stop("Invalid survey URL.")
    lines <- c(lines, "BEGIN:VEVENT",
      paste0("UID:", nonce, "-", i, "@ema-scheduler.local"),
      paste0("DTSTAMP:", now),
      paste0("DTSTART:", event_stamp(schedule$at[i])),
      paste0("DTEND:", event_stamp(schedule$at[i] + event_duration * 60)),
      paste0("SUMMARY:", ics_escape(event_title)),
      paste0("DESCRIPTION:", ics_escape(paste(c(event_message, event_url)[nzchar(c(event_message, event_url))],
                                               collapse = "
"))))
    if (nzchar(event_url)) lines <- c(lines, paste0("URL:", event_url))
    for (offset in unique(event_alerts)) {
      lines <- c(lines, "BEGIN:VALARM", "ACTION:DISPLAY",
        paste0("TRIGGER:", ifelse(offset < 0, "-", ""), "PT", abs(offset), "M"),
        paste0("DESCRIPTION:", ics_escape(event_title)), "END:VALARM")
    }
    lines <- c(lines, "END:VEVENT")
  }
  # 8. Use CRLF and fold lines for standard-compliant iCalendar output.
  lines <- c(lines, "END:VCALENDAR")
  content <- paste0(paste(vapply(lines, fold_ics_line, character(1)), collapse = "
"), "
")
  writeBin(charToRaw(enc2utf8(content)), file)
  invisible(file)
}
