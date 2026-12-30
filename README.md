# essr

<img src="docs/essr_hex.webp" alt="essr hexagonal logo" width="125" align="right">

**Experience sampling scheduler**

An open-source, survey-platform-independent calendar scheduling tool for ecological momentary assessment (EMA), experience sampling methods (ESM) and intensive longitudinal research.

Created by **Emanuele Fino (Queen's University Belfast)**, with AI-assisted implementation.

## [Launch essr](https://emafin.github.io/essr/)

The current browser version (0.3.0) runs directly in a web browser. No R installation, researcher account, participant ID or dedicated survey app is required. Use your own survey platform (e.g. Qualtrics, REDCap, Microsoft Forms or Google Forms).

essr generates schedules as iCalendar (.ics) files; participants' existing calendar apps deliver notifications. It does not collect survey responses, track participants or monitor notification delivery.

## How to use

1. Enter a project name and the number of distinct surveys (one by default). Each survey has its own configuration.
2. For each survey, enter its title, optional survey URL and event message. Select all days or specific weekdays, the number of assessment days, and a start date. The end date is calculated automatically.
3. Select time-zone behaviour and either fixed assessment times or semi-random windows. Set event duration and optional notification timings. An optional random seed allows semi-random schedules to be reproduced with the same settings and implementation.
4. Generate a combined preview, check the dates and times, and download the combined .ics file. A CSV schedule is also available for your records.
5. **Test the schedule and email the .ics file as an attachment to participants.** The recommended iPhone/iPad workflow requires opening the attachment directly in Apple's Mail app.

### Assessment days and dates

Only selected assessment days count towards the number of days. For example, selecting 14 assessment days, Mondays and Tuesdays, starting on Monday 4 January 2027, produces 14 assessment days ending on Tuesday 16 February 2027. If the selected start date falls on an excluded weekday, assessments begin on the next eligible day.

Dates are fixed when the calendar file is generated. Importing it later does not move the start date or initiate a countdown. Generate a suitable schedule for each participant or cohort before sharing it.

### Sampling methods and time zones

- Fixed times: assessments occur at the same specified times on every selected day.
- Semi-random windows: one assessment time is sampled within each non-overlapping window on each selected day. Times are fixed in the exported file. Different surveys may overlap, so check the preview.
- Participant's local calendar time (default): floating times are intended to follow the calendar's local clock. Some calendar clients assign a time zone on import.
- Fixed time zone: select UTC, the researcher's browser time zone or a supported named IANA time zone. These schedules represent absolute times, with daylight-saving adjustments where applicable.

The browser supports up to 20 distinct surveys, 365 assessment days per survey and 24 daily assessments per survey. Calendar apps may impose their own restrictions.

### Notifications and reminders

Researchers configure optional notification timings separately for each survey. The default is **0, 10, 20** minutes: a notification at the assessment time and two reminders 10 and 20 minutes later. Use 0 for a notification at the assessment time, negative values for earlier alerts, and positive values for later reminders. Leave the field blank for no explicit alarms. The calendar may still apply its own default reminders.

essr imposes no separate limit on the number of distinct alerts per event, but calendar providers may limit alerts (for example, to five or fewer), alter them or ignore imported alarms. Keep reminders within the intended response window.

Completing a questionnaire does **not** automatically cancel subsequent reminders. Participants should ignore or dismiss reminders for assessments they have already completed. Dismissing a notification may not cancel later scheduled alerts. essr cannot verify completion, enforce response windows or guarantee notification delivery.

## Participant instructions

[Open the illustrated participant guide](https://emafin.github.io/essr/#participant-guide) for iPhone/iPad and Android, including Samsung notification settings.

- **iPhone/iPad:** install Apple Mail and Calendar, configure a synchronised calendar account, and select a writable default calendar. Open the researcher's email in Apple Mail, select the .ics attachment, tap **Add All**, and verify the imported events. If the attachment does not open or only Siri suggestions appear, fully close both Mail and Calendar using the app switcher, reopen both, and retry.
- **Android:** open the researcher's emailed attachment and import it in a supported calendar app. If direct import is not supported, import the file into a dedicated calendar using Google Calendar on a computer, then synchronise it to the phone.

Enable calendar notifications and check lock-screen settings, sounds, Focus or Do Not Disturb, and time-zone behaviour. Import each schedule only once. Use a dedicated study calendar where possible to make removal easier.

**Before recruitment:** use the built-in test alert (approximately three minutes ahead) and a representative multi-event schedule. Check email import, event dates and times, survey links, notification delivery and follow-up reminders on every supported device and calendar provider. Importing events and delivering their alarms are separate behaviours and both require testing.

## Privacy and research use

The browser version generates files locally; essr has no participant database or response collection service. Survey platforms, email providers, calendar synchronisation services and website hosting may process data under their own policies. Optional external screenshots and help links contact their respective websites.

Use neutral event messages and avoid confidential information or identifiers in calendar files and survey links. Participants may see future prompts. Never publish participant-specific schedules or sensitive survey links in a public repository.

essr is a scheduling resource, not a complete EMA data-collection system. Researchers are responsible for protocol design, informed consent, data protection, response windows, compliance monitoring and validation of the generated schedules.

## Repository structure and hosting

| Path | Purpose |
| --- | --- |
| `docs/index.html` | Current, self-contained browser application and illustrated guide. |
| `docs/essr_hex.webp` | Project logo. |
| `app.R`, `R/scheduler.R` | Earlier, separate R/Shiny implementation. |
| `www/` | Resources for the R/Shiny implementation. |
| `tests/` | Tests for the browser scheduling logic and the separate R implementation. |
| `CITATION.cff`, `LICENSE`, `NOTICE.md` | Citation and licensing information. |

The live application is hosted on GitHub Pages from the `main` branch and `/docs` folder. To host your own copy, fork the repository and select **Settings → Pages → Deploy from a branch → main → /docs**. No Shiny server is needed for the browser version.

### Earlier R/Shiny implementation

The R/Shiny implementation is retained for teaching, development and reference. It is **not feature-equivalent to the current browser version**: scheduling, date rules and notification defaults may differ. Use the browser version for the current researcher and participant workflow. GitHub Pages does not execute server-side R.

To run the earlier implementation locally, open the repository in RStudio:

```r
# 1. Install dependencies once.
install.packages(c("shiny", "dplyr", "tibble"))

# 2. Start the earlier Shiny app from the repository root.
shiny::runApp(".")
```

### Tests

Run `node tests/test_static.cjs` to check the current browser scheduling logic and iCalendar output, and `Rscript tests/test_scheduler.R` to check the separate R implementation. Automated tests do not establish device-level notification compatibility.

## Citation and licence

Fino, E. (2026). *essr* (Version 0.3.0) [Computer software]. https://github.com/emafin/essr

If you use essr in research or teaching, please cite the software and acknowledge its creator.

Source code: [MIT licence](LICENSE). Original documentation and badge: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). External screenshots and linked third-party material remain subject to their respective owners' rights. See [NOTICE.md](NOTICE.md) and [CITATION.cff](CITATION.cff).

## Generative AI disclosure

ChatGPT (OpenAI GPT models) assisted with the development of the source code, interface and documentation. The software may contain errors and is provided as is. Researchers are responsible for validating the software, calendar files and notification delivery before use. The scheduler does not call GPT or send survey responses to OpenAI during normal operation. This independent resource is not endorsed by OpenAI, Apple, Google, Samsung, the R Foundation or Queen's University Belfast.
