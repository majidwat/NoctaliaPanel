local preferences = require("../lib/preferences.luau")
local settings = preferences.load()
local monthOffset = 0
local settingsExpanded = false

local function timezone()
  return settings.timezone ~= "" and settings.timezone or nil
end

local function format(pattern)
  return noctalia.formatTime(pattern, nil, timezone())
end

local function datePart(pattern, timestamp)
  return noctalia.formatTime(pattern, timestamp, timezone())
end

local function dayCell(day, isToday)
  return ui.column({
    align = "center",
    justify = "center",
    padding = 7,
    radius = 10,
    fill = isToday and "primary" or "transparent",
    flexGrow = 1,
  }, {
    ui.label({
      text = tostring(day),
      fontSize = 12,
      fontWeight = isToday and "bold" or "normal",
      color = isToday and "on_primary" or "on_surface",
    }),
  })
end

local function saveSettings()
  preferences.save(settings)
  render()
end

local function settingsCard()
  local timeOptions = { "24-hour", "12-hour" }
  local dateOptions = { "Long date", "Short date", "ISO date" }
  local weekOptions = { "Sunday first", "Monday first" }
  local timezoneOptions = { "System timezone", "Europe/Paris", "UTC", "Asia/Tehran" }

  local timeIndex = settings.timeFormat == "12h" and 1 or 0
  local dateIndex = settings.dateFormat == "short" and 1 or (settings.dateFormat == "iso" and 2 or 0)
  local weekIndex = settings.firstDay == "monday" and 1 or 0
  local timezoneIndex = 0
  for i = 2, #timezoneOptions do
    local zone = timezoneOptions[i]
    if settings.timezone == zone then timezoneIndex = i - 1 end
  end

  return ui.column({ gap = 9, padding = 12, fill = "surface_container", radius = 14 }, {
    ui.label({ text = "Clock & Calendar Settings", fontSize = 12, fontWeight = "bold" }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Time format", fontSize = 11, color = "secondary" }),
      ui.select({ options = timeOptions, selectedIndex = timeIndex, width = 145, controlSize = "sm", onChange = "setTimeFormat" }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Show seconds", fontSize = 11, color = "secondary" }),
      ui.toggle({ checked = settings.showSeconds, onChange = "setShowSeconds" }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Date format", fontSize = 11, color = "secondary" }),
      ui.select({ options = dateOptions, selectedIndex = dateIndex, width = 145, controlSize = "sm", onChange = "setDateFormat" }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Week starts", fontSize = 11, color = "secondary" }),
      ui.select({ options = weekOptions, selectedIndex = weekIndex, width = 145, controlSize = "sm", onChange = "setFirstDay" }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Timezone", fontSize = 11, color = "secondary" }),
      ui.select({ options = timezoneOptions, selectedIndex = timezoneIndex, width = 145, controlSize = "sm", onChange = "setTimezone" }),
    }),
  })
end

function render()
  local now = {
    year = tonumber(format("{:%Y}")),
    month = tonumber(format("{:%m}")),
    day = tonumber(format("{:%d}")),
  }
  local first = os.time({
    year = now.year,
    month = now.month + monthOffset,
    day = 1,
    hour = 12,
  })
  local year = tonumber(os.date("%Y", first))
  local month = tonumber(os.date("%m", first))
  local monthName = datePart("{:%B %Y}", first + 14 * 86400)
  local daysInMonth = tonumber(os.date("%d", os.time({
    year = year,
    month = month + 1,
    day = 0,
    hour = 12,
  })))
  local startWeekday = tonumber(datePart("{:%w}", first + 14 * 86400))
  local firstOffset = settings.firstDay == "monday" and 1 or 0
  startWeekday = (startWeekday - firstOffset) % 7

  local today = monthOffset == 0 and now.day or -1
  local rows = {}
  local weekdayNames = settings.firstDay == "monday"
    and { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
    or { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }

  local headers = {}
  for _, name in ipairs(weekdayNames) do
    table.insert(headers, ui.label({ text = name, fontSize = 10, color = "secondary", width = 34, textAlign = "center" }))
  end
  table.insert(rows, ui.row({ gap = 3 }, headers))

  local day = 1
  for week = 1, 6 do
    local cells = {}
    for weekday = 0, 6 do
      local slot = (week - 1) * 7 + weekday
      if slot < startWeekday or day > daysInMonth then
        table.insert(cells, ui.column({ flexGrow = 1, padding = 7 }, {
          ui.label({ text = " ", fontSize = 12 }),
        }))
      else
        table.insert(cells, dayCell(day, day == today))
        day = day + 1
      end
    end
    table.insert(rows, ui.row({ gap = 3 }, cells))
    if day > daysInMonth then break end
  end

  local timePattern = settings.timeFormat == "12h" and "{:%I:%M %p}" or "{:%H:%M}"
  if settings.showSeconds then
    timePattern = settings.timeFormat == "12h" and "{:%I:%M:%S %p}" or "{:%H:%M:%S}"
  end
  local datePatterns = {
    long = "{:%A, %d %B %Y}",
    short = "{:%d/%m/%Y}",
    iso = "{:%Y-%m-%d}",
  }
  local content = {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = format(timePattern), fontSize = 30, fontWeight = "bold" }),
        ui.label({ text = format(datePatterns[settings.dateFormat] or datePatterns.long), fontSize = 11, color = "secondary" }),
      }),
      ui.button({
        glyph = settingsExpanded and "settings-2" or "calendar-days",
        variant = "ghost",
        tooltip = settingsExpanded and "Hide settings" or "Clock and calendar settings",
        onClick = "toggleSettings",
      }),
    }),
  }

  if settingsExpanded then
    table.insert(content, settingsCard())
  end

  table.insert(content, ui.row({ align = "center", justify = "space_between" }, {
    ui.label({ text = monthName, fontSize = 15, fontWeight = "bold" }),
    ui.row({ gap = 4 }, {
      ui.button({ text = "‹", variant = "ghost", controlSize = "sm", onClick = "previousMonth" }),
      ui.button({ text = "›", variant = "ghost", controlSize = "sm", onClick = "nextMonth" }),
    }),
  }))
  table.insert(content, ui.column({ gap = 5 }, rows))

  panel.render(ui.scroll({ gap = 12, padding = 16, flexGrow = 1 }, content))
end

function toggleSettings()
  settingsExpanded = not settingsExpanded
  render()
end

function setTimeFormat(value)
  settings.timeFormat = tonumber(value) == 1 and "12h" or "24h"
  saveSettings()
end

function setShowSeconds(value)
  settings.showSeconds = value == "true"
  saveSettings()
end

function setDateFormat(value)
  local index = tonumber(value) or 0
  settings.dateFormat = index == 1 and "short" or (index == 2 and "iso" or "long")
  saveSettings()
end

function setFirstDay(value)
  settings.firstDay = tonumber(value) == 1 and "monday" or "sunday"
  saveSettings()
end

function setTimezone(value)
  local index = tonumber(value) or 0
  local zones = { "", "Europe/Paris", "UTC", "Asia/Tehran" }
  settings.timezone = zones[index + 1] or ""
  if settings.timezone ~= "" and not noctalia.isValidTimezone(settings.timezone) then
    settings.timezone = ""
    noctalia.notifyError("NoctaliaPanel", "The selected timezone is not available on this system.")
  end
  saveSettings()
end

function previousMonth()
  monthOffset = monthOffset - 1
  render()
end

function nextMonth()
  monthOffset = monthOffset + 1
  render()
end

function onOpen()
  settings = preferences.load()
  render()
end

function update()
  render()
end

noctalia.setUpdateInterval(1000)
render()
