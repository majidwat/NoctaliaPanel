local monthOffset = 0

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
  local startWeekday = tonumber(os.date("%w", first))
  local today = monthOffset == 0 and now.day or -1
  local rows = {}

  table.insert(rows, ui.row({ gap = 3 }, {
    ui.label({ text = "Sun", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Mon", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Tue", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Wed", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Thu", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Fri", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
    ui.label({ text = "Sat", fontSize = 10, color = "secondary", width = 34, textAlign = "center" }),
  }))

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

  panel.render(ui.column({ gap = 12, padding = 16 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = os.date("%H:%M"), fontSize = 30, fontWeight = "bold" }),
        ui.label({ text = os.date("%A, %d %B %Y"), fontSize = 11, color = "secondary" }),
      }),
      ui.glyph({ name = "calendar-days", size = 28, color = "secondary" }),
    }),
    ui.separator({}),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = monthName, fontSize = 15, fontWeight = "bold" }),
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

function onOpen()
  render()
end

function update()
  render()
end

noctalia.setUpdateInterval(60000)
render()
