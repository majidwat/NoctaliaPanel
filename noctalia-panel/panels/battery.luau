local batteryInfo = "Reading battery…"
local profile = "Power profile unavailable."

local function render()
  panel.render(ui.column({ gap = 10, padding = 16 }, {
    ui.label({ text = "Battery & Power", fontSize = 22, fontWeight = "bold" }),
    ui.scroll({ height = 160 }, { ui.label({ text = batteryInfo }) }),
    ui.separator({}),
    ui.label({ text = "Power profile", fontWeight = "bold" }),
    ui.label({ text = profile }),
    ui.row({ gap = 6 }, {
      ui.button({ text = "Power saver", onClick = "setSaver" }),
      ui.button({ text = "Balanced", onClick = "setBalanced" }),
      ui.button({ text = "Performance", onClick = "setPerformance" }),
    }),
    ui.button({ text = "Refresh", onClick = "refresh" }),
  }))
end

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    callback({ exitCode = 127, stdout = "", stderr = argv[1] .. " is not installed." })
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
  run({ "upower", "-i", "/org/freedesktop/UPower/devices/DisplayDevice" }, function(r)
    batteryInfo = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or (r.stderr ~= "" and r.stderr or "Battery information unavailable.")
  end)
  run({ "powerprofilesctl", "get" }, function(r)
    profile = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or (r.stderr ~= "" and r.stderr or "Power profile unavailable.")
  end)
end

function setSaver() run({ "powerprofilesctl", "set", "power-saver" }, function(r) profile = r.stdout .. r.stderr; refresh() end) end
function setBalanced() run({ "powerprofilesctl", "set", "balanced" }, function(r) profile = r.stdout .. r.stderr; refresh() end) end
function setPerformance() run({ "powerprofilesctl", "set", "performance" }, function(r) profile = r.stdout .. r.stderr; refresh() end) end

noctalia.setUpdateInterval(15000)
render()
