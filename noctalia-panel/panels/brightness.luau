local level = "Reading brightness…"

local function render()
  panel.render(ui.column({ gap = 12, padding = 16 }, {
    ui.label({ text = "Brightness", fontSize = 22, fontWeight = "bold" }),
    ui.label({ text = level }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "− 5%", onClick = "down" }),
      ui.button({ text = "+ 5%", onClick = "up" }),
    }),
    ui.button({ text = "Refresh", onClick = "refresh" }),
    ui.label({ text = "Requires brightnessctl and a supported backlight device.", color = "secondary" }),
  }))
end

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    level = "brightnessctl is not installed."
    render()
    return
  end
  noctalia.runAsync(argv, function(result)
    callback(result)
    render()
  end)
end

function update() refresh() end
function onOpen() refresh() end

function refresh()
  run({ "brightnessctl", "-m" }, function(r)
    level = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or (r.stderr ~= "" and r.stderr or "Brightness unavailable.")
  end)
end

function down() run({ "brightnessctl", "set", "5%-" }, function(r) level = r.stdout .. r.stderr; refresh() end) end
function up() run({ "brightnessctl", "set", "5%+" }, function(r) level = r.stdout .. r.stderr; refresh() end) end

noctalia.setUpdateInterval(5000)
render()
