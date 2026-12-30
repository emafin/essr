# essr

<img src="docs/essr_hex.webp" alt="essr hexagonal logo" width="125" align="right">

**Experience sampling scheduler.**

**Created by Emanuele Fino (Queen's University Belfast), with AI-assisted implementation.**
An open-source teaching and research starter project for ecological momentary assessment (EMA/ESM). Generate a single iCalendar (.ics) file with one or more surveys, fixed or semi-random schedules, optional day ranges, survey URLs and alerts. The calendar, not this tool, delivers notifications.

## Use the browser version

essr is survey-platform independent: use your own questionnaire or form application (e.g., Qualtrics, REDCap, Microsoft Forms or Google Forms). essr only generates calendar schedules and does not collect or store participant responses.

1. Choose a project duration from activation (today or tomorrow), start date + duration, or start and inclusive end dates.
2. Choose time-zone behaviour. The default is floating local clock time, intended to follow a participant's calendar. A fixed named zone is converted to UTC for each date, including daylight-saving transitions.
3. Create each survey with its own title, URL, fixed times or random windows, alert offsets and event duration. Optionally restrict it to first and last project days. Surveys may overlap; check the preview.
4. Generate the combined preview and export a calendar and/or CSV. No participant IDs are collected.
5. Share the calendar file, or, if the site is hosted, create an activation link for participants who need relative dates. They open a dedicated participant activation page and click **Activate & download .ics**. The researcher’s alert configuration is used without participant editing in that page. Random schedules are drawn at generation. A fixed random seed reproduces the same schedule under the same implementation and configuration; omit it or vary it for different schedules.

An ICS file contains actual dates, so simply importing a file cannot shift its dates relative to activation. The activation link stores project settings in the URL fragment and generates the file locally on the participant's device. It contains the survey URLs and is readable by anyone with the link; do not include any identifier, confidential URL or sensitive information. If you start today, earlier prompts may already be in the past; choose tomorrow for a full first day.

## Publish on GitHub Pages (recommended for students)

- **Static site:** `docs/index.html` is self-contained. Schedule generation runs on the device and does not need a server or account.
- **R Shiny:** `app.R` and `R/scheduler.R` are an independent R implementation that can run locally or on a Shiny server. GitHub Pages does not run server-side R. The shareable activation-link workflow is in the static version only.

1. Create a GitHub repository, e.g. `essr`.
2. Upload the contents of this project folder, including `docs/`, `app.R`, `R/`, `www/`, and the licence/citation files.
3. In repository Settings → Pages → Build and deployment, choose Deploy from a branch, your main branch and `/docs`; save.
4. Share the resulting Pages URL. Do not upload participant calendar exports or sensitive survey links to the repository.

## Run the R version

Open the project folder in RStudio, then execute:

```r
# 1. Install dependencies once.
install.packages(c("shiny", "dplyr", "tibble"))

# 2. Start the app from the repository root.
shiny::runApp(".")
```

The core functions can also be used in R directly:

```r
# 1. Load the functions.
source("R/scheduler.R")

# 2. Specify two different survey schedules.
morning <- tibble::tibble(from = "09:00", to = "11:00")
evening <- tibble::tibble(from = "18:00", to = "18:00")

# 3. Generate independent schedules using floating phone-local times.
a <- generate_schedule("2027-01-11", 14, morning, tz = "floating", seed = 42)
b <- generate_schedule("2027-01-11", 14, evening, tz = "floating")

# 4. Attach survey-specific links and reminder settings.
a <- a |> dplyr::mutate(title = "Morning survey", url = "https://example.org/morning",
                         message = "Please respond", duration = 30,
                         alerts = rep(list(0), dplyr::n()))
b <- b |> dplyr::mutate(title = "Evening survey", url = "https://example.org/evening",
                         message = "Please respond", duration = 30,
                         alerts = rep(list(c(0, 10)), dplyr::n()))

# 5. Merge and export one calendar.
schedule <- dplyr::bind_rows(a, b) |> dplyr::arrange(at)
write_ics(schedule, "EMA_schedule.ics", project = "My study")
```

The browser and R versions use different random-number algorithms. A numeric seed does not produce identical schedules across implementations.

## Calendar time zones

- **Floating (default):** the ICS DTSTART/DTEND omit Z and TZID according to RFC 5545. A conforming calendar treats them as wall-clock times. Some imports may resolve them to a calendar's zone, so travel behaviour and alerts need testing. CSV UTC fields are blank.
- **Fixed:** select a named IANA zone, UTC, or the browser device zone. Daily local times are converted to UTC; the participant sees their own local display of these absolute times.
- Avoid ambiguous overnight clock-transition times and windows spanning midnight. If the phone changes zone during a study, confirm the calendar's behaviour. The browser lists supported IANA time zones using the browser and a bundled identifier list; R lists OlsonNames().

## Notifications and completed surveys

Calendar alarms cannot detect a submitted questionnaire. **By default the tool sets one alert at assessment start.** Researchers can leave the alert offsets blank to export no explicit alarms, or set up to five offsets for each survey. Calendar clients may still apply their own default alerts. If a later alert is added, participants may dismiss it, or remove the individual event from an editable calendar once the survey is complete. They should not delete the whole schedule. Automatic conditional follow-ups would require an external system linked to survey completion, e.g. a survey webhook and an authorised notification service. No such integration is included.

Alert offsets are relative to the event start: 0 at start, negative before, positive after. Some calendar clients may override or ignore alarm settings. The tool cannot guarantee delivery, monitor compliance, or enforce survey response windows. Use a neutral message and pseudonymised survey links; calendar sync and lock-screen notifications may disclose event content. Calendar events may reveal future prompts.

## Participant onboarding

Both versions include iPhone and Android instructions, original illustrative diagrams for notification settings, optional actual external screenshots and links to official guides. The browser page includes a test alert approximately three minutes ahead. The Shiny app generates a test from server time. Always verify import, alert timing, correct URLs, sound, lock-screen display, Focus / Do Not Disturb and removal of individual events on each supported device.

## Tests

- `node tests/test_static.cjs` validates the actual browser core functions: fixed and random, reproducibility, multiple surveys/URLs/alarms, per-survey day ranges, activation and explicit dates, DST and floating/UTC timestamps, line folding and escaping.
- `Rscript tests/test_scheduler.R` tests the R implementation (requires R and dependencies).

The repository is a teaching prototype and has not yet been validated on physical phones.

## Citation and licence

Fino, E. (2026). *essr* (Version 0.2.3) [Computer software].

Code: MIT licence (retain copyright/licence notice). Original documentation and badge: CC BY 4.0 (credit Emanuele Fino, link to the licence, indicate changes). External screenshots remain the rights of their owners. See LICENSE, NOTICE.md and CITATION.cff.

## Generative AI disclosure

ChatGPT (OpenAI GPT models) assisted the development of the source code, interface and documentation. The software may contain errors and is provided as is; researchers are responsible for validating the software, calendar files and notification delivery before use. The scheduler does not call GPT or send survey responses to OpenAI during normal operation. OpenAI does not endorse this project.
