local function clockText()
  local clockFormat = noctalia.getConfig("clock_format") or "24h"
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local pattern
  if clockFormat == "12h" then
    pattern = showSeconds and "%I:%M:%S %p" or "%I:%M %p"
  else
    pattern = showSeconds and "%H:%M:%S" or "%H:%M"
  end
  return os.date(pattern)
end

function update()
  barWidget.setGlyph("calendar-clock")
  barWidget.setText(clockText())
  barWidget.setTooltip(os.date("%A, %d %B %Y"))
end

function onClick()
  noctalia.togglePanel("majidwat/noctalia-panel:calendar")
end

noctalia.setUpdateInterval(noctalia.getConfig("show_seconds") == true and 1000 or 60000)
