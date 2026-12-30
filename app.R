# 1. Load Shiny and the tidy schedule functions.
library(shiny)
source("R/scheduler.R")

# 2. Define a simple, reusable survey configuration panel.
survey_panel <- function(i) {
  prefix <- paste0("s", i, "_")
  wellPanel(
    h4(paste("Survey", i)),
    textInput(paste0(prefix, "title"), "Survey / notification title",
              paste("Time for survey", i)),
    textInput(paste0(prefix, "url"), "Survey URL (optional)", ""),
    textInput(paste0(prefix, "message"), "Message", "Please complete your questionnaire."),
    radioButtons(paste0(prefix, "mode"), "Sampling", c("Fixed" = "fixed", "Semi-random" = "random")),
    conditionalPanel(paste0("input.", prefix, "mode == 'fixed'"),
                     textAreaInput(paste0(prefix, "fixed"), "One time per line", "09:00\n13:00\n18:00")),
    conditionalPanel(paste0("input.", prefix, "mode == 'random'"),
                     textAreaInput(paste0(prefix, "windows"), "One HH:MM-HH:MM window per line",
                                   "09:00-11:00\n13:00-15:00\n18:00-20:00"),
                     textInput(paste0(prefix, "seed"), "Random seed (optional)", "")),
    numericInput(paste0(prefix, "duration"), "Event duration (minutes)", 30, min = 1, max = 120),
    textInput(paste0(prefix, "alerts"), "Alert offsets (minutes, comma-separated; optional)", "0"),
    helpText("Researcher-controlled: 0 = at event (default); -5 = five minutes before; 10 = ten minutes after. Blank = no explicit calendar alarms. Later alerts are not cancelled automatically after completion; clients may add defaults."),
    numericInput(paste0(prefix, "first"), "First project day", 1, min = 1, max = 365),
    textInput(paste0(prefix, "last"), "Last project day (blank = project end)", "")
  )
}

# 3. Configure the researcher interface and local browser date/time-zone detection.
ui <- fluidPage(
  tags$head(
    tags$style(HTML(".brand{display:flex;align-items:center;gap:16px;padding:15px 0}.hex-badge{width:98px;height:110px;background:#e4002b;clip-path:polygon(50% 0,98% 24%,98% 76%,50% 100%,2% 76%,2% 24%);color:white;display:flex;flex-direction:column;align-items:center;justify-content:center;font-weight:700;line-height:1.15}.hex-badge b{font-size:27px;color:#ffe5a0}.hex-badge small{font-size:10px;text-align:center}.brand h1{font-size:30px;margin:0}.brand p{color:#61585d;margin:5px 0}.well{background:#fff8fa}.intro{background:#fff0f3;padding:12px 16px;border-radius:8px;margin-bottom:15px}body{background:#e4002b;color:#28252a}.container-fluid{max-width:1200px}.brand{color:white}.brand p{color:#fff2f4}.hex-badge{background:#a6192e;outline:2px solid white}.row>.col-sm-8{background:#fff;border-radius:12px;padding:18px;margin-bottom:18px}.btn-primary{background:#e4002b;border-color:#a6192e}.btn-primary:hover,.btn-primary:focus{background:#a6192e;border-color:#a6192e}a{color:#a6192e}.well{border-color:#ecd7dc}.essr-logo{width:98px;height:114px;object-fit:contain;flex:none}")),
    tags$script(HTML("$(document).on('shiny:connected',function(){let d=new Date(),p=n=>String(n).padStart(2,'0');Shiny.setInputValue('browser_date',d.getFullYear()+'-'+p(d.getMonth()+1)+'-'+p(d.getDate()),{priority:'event'});Shiny.setInputValue('browser_zone',Intl.DateTimeFormat().resolvedOptions().timeZone,{priority:'event'});});"))
  ),
  tags$div(class = "brand", tags$img(src = "essr_hex.webp", alt = "essr hexagonal logo", class = "essr-logo"),
           tags$div(h1("essr"), p("Experience sampling scheduler · Generate shareable EMA calendar files."), p("Developed by Emanuele Fino · Queen’s University Belfast"))),
  tags$div(class = "intro", strong("How to use"), p("essr is survey-platform independent: use your own questionnaire or form application (e.g., Qualtrics, REDCap, Microsoft Forms or Google Forms). essr only generates calendar schedules and does not collect or store participant responses."), tags$ol(
    tags$li("Choose project dates or a duration from activation, and time-zone behaviour."),
    tags$li("Configure each survey's schedule, survey URL and reminders."),
    tags$li("Generate and preview the combined schedule, download the ICS, and test alerts on participants' phones.")),
    p("An existing ICS file cannot shift dates on import. Relative dates are calculated at generation. Use the GitHub Pages version to share an activation link.")),
  sidebarLayout(
    sidebarPanel(
      textInput("project", "Project name", "EMA Research Schedule"),
      selectInput("date_mode", "Project dates", c("X days from activation" = "activation",
                  "Start date + duration" = "duration", "Start and end dates (inclusive)" = "range")),
      conditionalPanel("input.date_mode == 'activation'", selectInput("offset", "Activation start", c("Today" = "0", "Tomorrow (full first day)" = "1"))),
      conditionalPanel("input.date_mode != 'activation'", dateInput("start", "Start date", Sys.Date())),
      conditionalPanel("input.date_mode == 'range'", dateInput("end", "End date (inclusive)", Sys.Date()+13)),
      conditionalPanel("input.date_mode != 'range'", numericInput("days", "Duration (days)", 14, min = 1, max = 365)),
      selectizeInput("tz", "Time-zone behaviour",
        choices = c("Participant local clock (floating, default)" = "floating",
                    "This browser device zone (fixed)" = "browser", "UTC (fixed)" = "UTC",
                    sort(setdiff(OlsonNames(), "UTC"))), selected = "floating"),
      helpText("Floating dates aim to follow the phone clock. Some calendar apps fix the zone at import; test on actual devices."),
      numericInput("n_surveys", "Number of surveys", 1, min = 1, max = 20),
      actionButton("generate", "Generate preview", class = "btn-primary"),
      downloadButton("test", "Test alert (+3 min)")
    ),
    mainPanel(
      h3("Survey configurations"),
      # Panels remain mounted to preserve previously entered values.
      lapply(seq_len(20), function(i) conditionalPanel(paste0("input.n_surveys >= ", i), survey_panel(i))),
      h3("Combined schedule preview"),
      textOutput("count"),
      tableOutput("preview"),
      downloadButton("ics", "Download combined .ics"),
      downloadButton("csv", "Download schedule CSV"),
      hr(),
      h3("Participant instructions"),
      tags$a(href = "participant-guide.html", target = "_blank", "Open illustrated guide in a new tab"),
      tags$iframe(src = "participant-guide.html", title = "Illustrated instructions",
                  style = "width:100%;height:1000px;border:0"),
      p("© 2026 Emanuele Fino. Code: MIT; original documentation and badge: CC BY 4.0. Created with AI-assisted implementation."),
      p(strong("Generative AI disclosure: "), "ChatGPT (OpenAI GPT models) assisted the development of the source code, interface and documentation. The software may contain errors and is provided as is; researchers are responsible for validating the software, calendar files and notification delivery before use. The scheduler does not call GPT or send survey responses to OpenAI during normal operation. OpenAI does not endorse this project.")
    )
  )
)

# 4. Resolve dates and validate survey settings.
server <- function(input, output, session) {
  result <- eventReactive(input$generate, {
    tz <- input$tz
    if (tz == "browser") tz <- input$browser_zone
    validate(need(length(tz) == 1 && tz %in% c("floating", "UTC", OlsonNames()), "Choose a valid time zone."))
    start <- input$start
    if (input$date_mode == "activation") {
      if (tz == "floating") {
        req(input$browser_date)
        start <- as.Date(input$browser_date)
      } else {
        start <- as.Date(format(Sys.time(), "%Y-%m-%d", tz = tz))
      }
    }
    if (input$date_mode == "activation") start <- start + as.integer(input$offset)
    days <- input$days
    if (input$date_mode == "range") days <- as.integer(input$end - start) + 1L
    validate(need(!is.na(days) && days >= 1 && days <= 365, "Use 1–365 project days."))
    validate(need(nzchar(trimws(input$project)), "Enter a project name."))
    validate(need(input$n_surveys >= 1 && input$n_surveys <= 20 &&
                  input$n_surveys == as.integer(input$n_surveys), "Choose 1–20 surveys."))
    schedules <- vector("list", input$n_surveys)

    # 5. Generate each survey's independent schedule and attach its metadata.
    for (i in seq_len(input$n_surveys)) {
      p <- paste0("s", i, "_")
      title <- input[[paste0(p, "title")]]
      url <- input[[paste0(p, "url")]]
      duration <- input[[paste0(p, "duration")]]
      message <- input[[paste0(p, "message")]]
      alerts_input <- trimws(input[[paste0(p, "alerts")]])
      alerts_text <- if (nzchar(alerts_input)) trimws(strsplit(alerts_input, ",", fixed = TRUE)[[1]]) else character()
      validate(need(all(grepl("^[-+]?[0-9]+$", alerts_text)), "Enter valid alert offsets or leave blank."))
      alerts <- unique(as.integer(alerts_text))
      validate(need(length(alerts) <= 5 && all(!is.na(alerts) & abs(alerts) <= 1440), "Use 0–5 alerts within +/-1440 minutes."))
      validate(need(nzchar(trimws(title)) && duration >= 1 && duration <= 120, "Each survey needs a title and valid duration."))
      validate(need(!nzchar(url) || grepl("^https?://[^[:space:]]+$", url), "Enter a valid HTTP(S) URL."))
      seed <- NULL
      if (input[[paste0(p, "mode")]] == "fixed") {
        times <- trimws(strsplit(input[[paste0(p, "fixed")]], "\n", fixed = TRUE)[[1]])
        windows <- tibble(from = times[nzchar(times)], to = times[nzchar(times)])
      } else {
        rows <- trimws(strsplit(input[[paste0(p, "windows")]], "\n", fixed = TRUE)[[1]])
        split <- strsplit(rows[nzchar(rows)], "-", fixed = TRUE)
        validate(need(all(lengths(split) == 2), "Use HH:MM-HH:MM windows."))
        windows <- tibble(from = trimws(vapply(split, "[", character(1), 1)),
                          to = trimws(vapply(split, "[", character(1), 2)))
        seed_text <- input[[paste0(p, "seed")]]
        if (nzchar(seed_text)) seed <- suppressWarnings(as.integer(seed_text))
        validate(need(is.null(seed) || !is.na(seed), "Use an integer seed."))
      }
      first <- input[[paste0(p, "first")]]
      last_text <- input[[paste0(p, "last")]]
      last <- if (nzchar(last_text)) suppressWarnings(as.integer(last_text)) else days
      validate(need(!is.na(first) && !is.na(last) && first == as.integer(first) &&
                    first >= 1 && last >= first && last <= days, "Survey day ranges must fit the project."))
      schedules[[i]] <- generate_schedule(start + first - 1, last - first + 1, windows, tz, seed) |>
        mutate(title = title, url = url, message = message, duration = duration,
               alerts = rep(list(alerts), n()))
    }
    schedule <- bind_rows(schedules) |> arrange(at)
    list(schedule = schedule, project = input$project, surveys = input$n_surveys)
  })

  # 6. Preview and export the generated project (settings are frozen at generation).
  output$count <- renderText(paste(nrow(result()$schedule), "assessments across", result()$surveys, "surveys"))
  output$preview <- renderTable(result()$schedule |> select(date, title, time) |> head(50))
  output$ics <- downloadHandler(
    filename = function() "EMA_schedule.ics", contentType = "text/calendar",
    content = function(file) write_ics(result()$schedule, file, project = result()$project))
  output$csv <- downloadHandler(
    filename = function() "EMA_schedule.csv", contentType = "text/csv",
    content = function(file) {
      out <- result()$schedule |>
        mutate(utc_datetime = if_else(time_zone == "floating", "",
                                      format(at, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))) |>
        select(date, title, time, time_zone, utc_datetime)
      write.csv(out, file, row.names = FALSE)
    })

  # 7. Create an absolute near-future test using the first survey URL.
  output$test <- downloadHandler(
    filename = function() "EMA_test.ics", contentType = "text/calendar",
    content = function(file) {
      at <- as.POSIXct(ceiling((as.numeric(Sys.time()) + 180) / 60) * 60,
                       origin = "1970-01-01", tz = "UTC")
      url <- input$s1_url
      if (!nzchar(url)) url <- "https://www.google.com/"
      write_ics(tibble(at = at), file, "EMA test alert", "Tap the event and open the link.", url, 5, 0)
    })
}

# 8. Launch the application.
shinyApp(ui, server)
