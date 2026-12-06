local monthOffset = 0
local theme = noctalia.state.get("theme") or {}

local function loadSavedTheme()
  local shared = noctalia.state.get("theme")
  if type(shared) == "table" and next(shared) ~= nil then
    theme = shared
    return
  end
  local dir = noctalia.pluginDataDir()
  local raw = dir and noctalia.readFile(dir .. "/theme-studio.json") or nil
  if raw then
    local ok, decoded = pcall(noctalia.json.decode, raw)
    if ok and type(decoded) == "table" and type(decoded.theme) == "table" then
      theme = decoded.theme
      noctalia.state.set("theme", theme)
    end
  end
end

loadSavedTheme()

local nativeLabel = ui.label
local nativeGlyph = ui.glyph

local function themedLabel(props)
  if props.color == nil then props.color = theme.text or "on_surface" end
  if props.fontSize == nil then props.fontSize = theme.fontSize or 12 end
  return nativeLabel(props)
end

local function themedGlyph(props)
  if props.color == nil then props.color = theme.text or "on_surface" end
  if props.size == nil then props.size = theme.iconSize or 17 end
  return nativeGlyph(props)
end

noctalia.state.watch("theme", function(value)
  if type(value) == "table" then theme = value; render() end
end)

local function dayCell(day, isToday)
  return ui.column({
    align = "center",
    justify = "center",
    padding = 7,
    radius = 10,
    fill = isToday and (theme.accent or "primary") or "transparent",
    flexGrow = 1,
  }, {
    themedLabel({
      text = tostring(day),
      fontSize = theme.fontSize or 12,
      fontWeight = isToday and "bold" or "normal",
      color = isToday and "on_primary" or (theme.text or "on_surface"),
    }),
  })
end

function render()
  local now = os.date("*t")
  local first = os.time({
    year = now.year,
    month = now.month + monthOffset,
    day = 1,
    hour = 12,
  })
  local year = tonumber(os.date("%Y", first))
  local month = tonumber(os.date("%m", first))
  local monthName = os.date("%B %Y", first)
  local daysInMonth = tonumber(os.date("%d", os.time({
    year = year,
    month = month + 1,
    day = 0,
    hour = 12,
  })))
  local weekStart = noctalia.getConfig("week_start") or "monday"
  local startWeekday = tonumber(os.date("%w", first))
  if weekStart == "monday" then
    startWeekday = (startWeekday + 6) % 7
  end
  local weekdays = weekStart == "monday"
    and { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
    or { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
  local clockFormat = noctalia.getConfig("clock_format") or "24h"
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local timePattern
  if clockFormat == "12h" then
    timePattern = showSeconds and "%I:%M:%S %p" or "%I:%M %p"
  else
    timePattern = showSeconds and "%H:%M:%S" or "%H:%M"
  end
  local today = monthOffset == 0 and now.day or -1
  local rows = {}

  local weekdayCells = {}
  for _, weekdayName in ipairs(weekdays) do
    table.insert(weekdayCells, themedLabel({
      text = weekdayName,
      fontSize = math.max(8, (theme.fontSize or 12) - 2),
      color = theme.muted or "secondary",
      width = 34,
      textAlign = "center",
    }))
  end
  table.insert(rows, ui.row({ gap = 3 }, weekdayCells))

  local day = 1
  for week = 1, 6 do
    local cells = {}
    for weekday = 0, 6 do
      local slot = (week - 1) * 7 + weekday
      if slot < startWeekday or day > daysInMonth then
        table.insert(cells, ui.column({ flexGrow = 1, padding = 7 }, {
          themedLabel({ text = " ", fontSize = theme.fontSize or 12 }),
        }))
      else
        table.insert(cells, dayCell(day, day == today))
        day = day + 1
      end
    end
    table.insert(rows, ui.row({ gap = 3 }, cells))
    if day > daysInMonth then break end
  end

  theme = noctalia.state.get("theme") or theme
  panel.render(ui.column({ gap = theme.gap or 12, padding = theme.padding or 16, fill = theme.panel or "transparent", radius = theme.panelRadius or 0 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        themedLabel({ text = os.date(timePattern), fontSize = (theme.titleSize or 17) + 13, fontWeight = "bold", color = theme.text or "on_surface" }),
        themedLabel({ text = os.date("%A, %d %B %Y"), fontSize = 11, color = theme.muted or "secondary" }),
      }),
      ui.row({ align = "center", gap = 5 }, {
        themedGlyph({ name = "calendar-days", size = theme.iconSize or 26, color = theme.muted or "secondary" }),
        ui.button({ glyph = "settings", variant = "ghost", tooltip = "Plugin settings", onClick = "openPluginSettings" }),
        ui.button({ glyph = "x", variant = "ghost", tooltip = "Close preview", onClick = "closePreview" }),
      }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = monthName, fontSize = theme.titleSize or 15, fontWeight = "bold", color = theme.text or "on_surface" }),
      ui.row({ gap = 4 }, {
        ui.button({ text = "‹", variant = "ghost", controlSize = "sm", onClick = "previousMonth" }),
        ui.button({ text = "›", variant = "ghost", controlSize = "sm", onClick = "nextMonth" }),
      }),
    }),
    ui.column({ gap = 5 }, rows),
  }))
end

function previousMonth()
  monthOffset = monthOffset - 1
  render()
end

function nextMonth()
  monthOffset = monthOffset + 1
  render()
end

function openPluginSettings()
  noctalia.openSettings()
end

function closePreview()
  panel.close()
end

function onOpen()
  loadSavedTheme()
  render()
end

function update()
  render()
end

noctalia.setUpdateInterval(noctalia.getConfig("show_seconds") == true and 1000 or 60000)
render()
