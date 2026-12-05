local monthOffset = 0

local function buildCalendar()
  local now = os.date("*t")
  local first = os.time({ year = now.year, month = now.month + monthOffset, day = 1, hour = 12 })
  local year = tonumber(os.date("%Y", first))
  local month = tonumber(os.date("%m", first))
  local monthName = os.date("%B %Y", first)
  local offset = tonumber(os.date("%w", first))
  local daysInMonth = tonumber(os.date("%d", os.time({ year = year, month = month + 1, day = 0, hour = 12 })))
  local rows = {}

  table.insert(rows, ui.row({ gap = 2 }, {
    ui.label({ text = "Su", color = "secondary" }),
    ui.label({ text = "Mo", color = "secondary" }),
    ui.label({ text = "Tu", color = "secondary" }),
    ui.label({ text = "We", color = "secondary" }),
    ui.label({ text = "Th", color = "secondary" }),
    ui.label({ text = "Fr", color = "secondary" }),
    ui.label({ text = "Sa", color = "secondary" }),
  }))

  for week = 0, 5 do
    local cells = {}
    for weekday = 1, 7 do
      local day = week * 7 + weekday - offset
      local label = day >= 1 and day <= daysInMonth and tostring(day) or " "
      local isToday = day == now.day and monthOffset == 0
      table.insert(cells, ui.label({
        text = label,
        color = isToday and "primary" or "on_surface",
        fontWeight = isToday and "bold" or "normal",
      }))
    end
    table.insert(rows, ui.row({ gap = 2 }, cells))
  end

  return monthName, rows
end

local function render()
  local monthName, calendarRows = buildCalendar()
  panel.render(ui.column({ gap = 10, padding = 16 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.button({ text = "‹", onClick = "previousMonth" }),
      ui.label({ text = monthName, fontSize = 18, fontWeight = "bold" }),
      ui.button({ text = "›", onClick = "nextMonth" }),
    }),
    ui.label({ text = os.date("%H:%M:%S"), fontSize = 34, fontWeight = "bold", textAlign = "center" }),
    ui.label({ text = os.date("%A, %d %B %Y"), color = "secondary", textAlign = "center" }),
    ui.separator({}),
    ui.column({ gap = 5 }, calendarRows),
    ui.button({ text = "Today", onClick = "goToday" }),
  }))
end

function update()
  render()
end

function onOpen()
  render()
end

function previousMonth()
  monthOffset = monthOffset - 1
  render()
end

function nextMonth()
  monthOffset = monthOffset + 1
  render()
end

function goToday()
  monthOffset = 0
  render()
end

noctalia.setUpdateInterval(1000)
render()
