local preferences = require("../lib/preferences.luau")

function update()
  local settings = preferences.load()
  local pattern = settings.timeFormat == "12h" and "{:%I:%M %p}" or "{:%H:%M}"
  if settings.showSeconds then
    pattern = settings.timeFormat == "12h" and "{:%I:%M:%S %p}" or "{:%H:%M:%S}"
  end
  local zone = settings.timezone ~= "" and settings.timezone or nil
  local time = noctalia.formatTime(pattern, nil, zone)
  local datePatterns = {
    long = "{:%A, %d %B %Y}",
    short = "{:%d/%m/%Y}",
    iso = "{:%Y-%m-%d}",
  }
  local date = noctalia.formatTime(datePatterns[settings.dateFormat] or datePatterns.long, nil, zone)

  barWidget.setGlyph("calendar-clock")
  barWidget.setText(time)
  barWidget.setTooltip(date .. "\nOpen calendar settings")
end

noctalia.setUpdateInterval(1000)

function onClick()
  noctalia.togglePanel("majidwat/noctalia-panel:calendar")
end
