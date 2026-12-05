local wifiOn = false
local bluetoothOn = false
local dndOn = false
local wifiStatus = "Checking…"
local bluetoothStatus = "Checking…"
local outputStatus = "—"
local batteryStatus = "—"
local batteryPercent = 0
local powerProfile = "balanced"
local brightness = 50
local volume = 50
local ssid = ""
local password = ""
local networks = ""
local deviceAddress = ""
local bluetoothDevices = ""
local monthOffset = 0

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    if callback then callback({ exitCode = 127, stdout = "", stderr = argv[1] .. " is not installed." }) end
    return
  end
  noctalia.runAsync(argv, function(result)
    if callback then callback(result) end
    render()
  end)
end

local function card(children, extra)
  local props = { gap = 10, padding = 13, fill = "surface_container/0.82", radius = 18 }
  if extra then
    for k, v in pairs(extra) do props[k] = v end
  end
  return ui.column(props, children)
end

local function iconTile(title, glyph, checked, status, callback)
  return ui.column({ gap = 8, padding = 12, fill = checked and "primary" or "surface_container_high", radius = 15, flexGrow = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.glyph({ name = glyph, size = 21, color = checked and "on_primary" or "on_surface" }),
      ui.toggle({ checked = checked, onChange = callback }),
    }),
    ui.label({ text = title, fontWeight = "bold", color = checked and "on_primary" or "on_surface" }),
    ui.label({ text = status, fontSize = 10, color = checked and "on_primary/0.8" or "secondary" }),
  })
end

local function readVolume()
  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" }, function(r)
    if r.exitCode == 0 then
      local n = tonumber(r.stdout:match("([%d%.]+)"))
      if n then volume = math.floor(math.min(1, n) * 100 + 0.5) end
      outputStatus = r.stdout:find("MUTED", 1, true) and "Muted" or (tostring(volume) .. "%")
    else outputStatus = "Unavailable" end
  end)
end

function render()
  local now = os.date("*t")
  local first = os.time({ year = now.year, month = now.month + monthOffset, day = 1, hour = 12 })
  local monthName = os.date("%B %Y", first)
  panel.render(ui.column({ gap = 9, padding = 12, flexGrow = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Control Center", fontSize = 18, fontWeight = "bold" }),
      ui.row({ align = "center", gap = 6 }, {
        ui.label({ text = os.date("%H:%M"), fontSize = 13, color = "secondary" }),
        ui.button({ glyph = "refresh-cw", variant = "ghost", tooltip = "Refresh", onClick = "refreshAll" }),
      }),
    }),
    ui.scroll({ gap = 9, flexGrow = 1 }, {
      card({
        ui.label({ text = "Connectivity", fontSize = 12, fontWeight = "bold", color = "secondary" }),
        ui.row({ gap = 8 }, {
          iconTile("Wi-Fi", "wifi", wifiOn, wifiStatus, "setWifi"),
          iconTile("Bluetooth", "bluetooth", bluetoothOn, bluetoothStatus, "setBluetooth"),
        }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Scan networks", glyph = "radar", variant = "ghost", onClick = "scanWifi" }),
          ui.button({ text = "Find devices", glyph = "bluetooth-searching", variant = "ghost", onClick = "scanBluetooth" }),
        }),
        ui.label({ text = networks, fontSize = 10, color = "secondary" }),
        ui.input({ value = ssid, placeholder = "Wi-Fi network name", controlSize = "sm", onChange = "setSSID" }),
        ui.input({ value = password, placeholder = "Password", password = true, controlSize = "sm", onChange = "setPassword" }),
        ui.button({ text = "Join network", variant = "secondary", controlSize = "sm", onClick = "connectWifi" }),
        ui.label({ text = bluetoothDevices, fontSize = 10, color = "secondary" }),
        ui.input({ value = deviceAddress, placeholder = "Bluetooth device address", controlSize = "sm", onChange = "setDeviceAddress" }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Connect", controlSize = "sm", onClick = "connectBluetooth" }),
          ui.button({ text = "Disconnect", controlSize = "sm", variant = "ghost", onClick = "disconnectBluetooth" }),
        }),
      }),
      card({
        ui.label({ text = "Sound", fontSize = 12, fontWeight = "bold", color = "secondary" }),
        ui.row({ align = "center", gap = 8 }, {
          ui.glyph({ name = "volume-1", size = 18 }),
          ui.slider({ min = 0, max = 100, step = 1, value = volume, flexGrow = 1, onChange = "setVolume" }),
          ui.glyph({ name = "volume-2", size = 18 }),
          ui.label({ text = tostring(volume) .. "%", fontSize = 11 }),
        }),
        ui.row({ align = "center", justify = "space_between" }, {
          ui.label({ text = "Output volume", color = "secondary", fontSize = 10 }),
          ui.label({ text = outputStatus, fontSize = 10 }),
        }),
      }),
      card({
        ui.label({ text = "Display", fontSize = 12, fontWeight = "bold", color = "secondary" }),
        ui.row({ align = "center", gap = 8 }, {
          ui.glyph({ name = "sun-dim", size = 18 }),
          ui.slider({ min = 0, max = 100, step = 1, value = brightness, flexGrow = 1, onChange = "setBrightness" }),
          ui.glyph({ name = "sun", size = 18 }),
          ui.label({ text = tostring(brightness) .. "%", fontSize = 11 }),
        }),
      }),
      ui.row({ gap = 8 }, {
        card({
          ui.row({ align = "center", gap = 7 }, {
            ui.glyph({ name = "battery-full", size = 19 }),
            ui.label({ text = "Battery", fontWeight = "bold", fontSize = 12 }),
          }),
          ui.ring({ progress = batteryPercent / 100, width = 48, height = 48, fill = "primary", track = "surface_variant", thickness = 4 }),
          ui.label({ text = batteryStatus, fontSize = 10, color = "secondary" }),
        }, { flexGrow = 1 }),
        card({
          ui.row({ align = "center", gap = 7 }, {
            ui.glyph({ name = "zap", size = 19 }),
            ui.label({ text = "Power mode", fontWeight = "bold", fontSize = 12 }),
          }),
          ui.label({ text = powerProfile, fontSize = 11, color = "secondary" }),
          ui.button({ text = "Low Power", controlSize = "sm", onClick = "setSaver" }),
          ui.button({ text = "Balanced", controlSize = "sm", onClick = "setBalanced" }),
        }, { flexGrow = 1 }),
      }),
      card({
        ui.row({ align = "center", justify = "space_between" }, {
          ui.row({ align = "center", gap = 7 }, {
            ui.glyph({ name = "moon", size = 18 }),
            ui.label({ text = "Focus", fontWeight = "bold", fontSize = 12 }),
          }),
          ui.toggle({ checked = dndOn, onChange = "setDnd" }),
        }),
        ui.label({ text = dndOn and "Do Not Disturb is on" or "Do Not Disturb is off", fontSize = 10, color = "secondary" }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Clear notifications", variant = "ghost", controlSize = "sm", onClick = "clearActive" }),
          ui.button({ text = "Clear history", variant = "ghost", controlSize = "sm", onClick = "clearHistory" }),
        }),
      }),
      card({
        ui.row({ align = "center", justify = "space_between" }, {
          ui.label({ text = monthName, fontWeight = "bold", fontSize = 12 }),
          ui.row({ gap = 4 }, {
            ui.button({ text = "‹", variant = "ghost", controlSize = "sm", onClick = "previousMonth" }),
            ui.button({ text = "›", variant = "ghost", controlSize = "sm", onClick = "nextMonth" }),
          }),
        }),
        ui.label({ text = os.date("%A, %d %B %Y"), fontSize = 11, color = "secondary" }),
      }),
    }),
  }))
end

function refreshAll()
  run({ "nmcli", "-t", "-f", "WIFI", "radio" }, function(r) wifiOn = r.exitCode == 0 and r.stdout:lower():find("enabled", 1, true) ~= nil; wifiStatus = wifiOn and "Connected / enabled" or "Off" end)
  run({ "bluetoothctl", "show" }, function(r) bluetoothOn = r.exitCode == 0 and r.stdout:find("Powered: yes", 1, true) ~= nil; bluetoothStatus = bluetoothOn and "On" or "Off" end)
  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" }, function(r)
    if r.exitCode == 0 then local n = tonumber(r.stdout:match("([%d%.]+)")); if n then volume = math.floor(math.min(1, n) * 100 + 0.5) end; outputStatus = r.stdout:find("MUTED", 1, true) and "Muted" or (tostring(volume) .. "%") end
  end)
  run({ "brightnessctl", "-m" }, function(r) if r.exitCode == 0 then local n = tonumber(r.stdout:match(",(%d+)%%")); if n then brightness = n end end end)
  run({ "upower", "-i", "/org/freedesktop/UPower/devices/DisplayDevice" }, function(r)
    if r.exitCode == 0 then local n = tonumber(r.stdout:match("percentage:%s*(%d+)")); if n then batteryPercent = n end; batteryStatus = r.stdout:match("percentage:%s*([^\n]+)") or "Available" end
  end)
  run({ "powerprofilesctl", "get" }, function(r) if r.exitCode == 0 then powerProfile = r.stdout:gsub("%s+$", "") end end)
  run({ "noctalia", "msg", "notification-dnd-status" }, function(r) if r.exitCode == 0 then local v = r.stdout:lower(); dndOn = v:find("true", 1, true) ~= nil or v:find("enabled", 1, true) ~= nil or v:find("on", 1, true) ~= nil end end)
end

function onOpen() refreshAll() end
function update() render() end
function setWifi(value)
  local enabled = value == true or value == "true"
  run({ "nmcli", "radio", "wifi", enabled and "on" or "off" }, function() wifiOn = enabled; wifiStatus = enabled and "Turning on…" or "Off" end)
end
function setBluetooth(value)
  local enabled = value == true or value == "true"
  run({ "bluetoothctl", "power", enabled and "on" or "off" }, function() bluetoothOn = enabled; bluetoothStatus = enabled and "Turning on…" or "Off" end)
end
function scanWifi()
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(r) networks = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "Scan failed" end)
end
function scanBluetooth()
  run({ "bluetoothctl", "devices" }, function(r) bluetoothDevices = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "No devices found" end)
end
function setSSID(v) ssid = v end
function setPassword(v) password = v end
function setDeviceAddress(v) deviceAddress = v end
function connectWifi()
  if ssid == "" then return end
  local args = { "nmcli", "device", "wifi", "connect", ssid }
  if password ~= "" then table.insert(args, "password"); table.insert(args, password) end
  run(args, function(r) wifiStatus = r.exitCode == 0 and "Connected" or "Connection failed"; if r.exitCode == 0 then password = "" end end)
end
function connectBluetooth() if deviceAddress ~= "" then run({ "bluetoothctl", "connect", deviceAddress }, function(r) bluetoothStatus = r.exitCode == 0 and "Connected" or "Connection failed" end) end end
function disconnectBluetooth() if deviceAddress ~= "" then run({ "bluetoothctl", "disconnect", deviceAddress }, function(r) bluetoothStatus = r.exitCode == 0 and "Disconnected" or "Disconnect failed" end) end end
function setVolume(v)
  local n = tonumber(v)
  if n then volume = math.max(0, math.min(100, n)); run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", tostring(volume / 100) }, function() outputStatus = tostring(volume) .. "%" end) end
end
function setBrightness(v)
  local n = tonumber(v)
  if n then brightness = math.max(0, math.min(100, n)); run({ "brightnessctl", "set", tostring(brightness) .. "%" }, function() end) end
end
function setDnd(v)
  local enabled = v == true or v == "true"
  if enabled ~= dndOn then run({ "noctalia", "msg", "notification-dnd-toggle" }, function() dndOn = enabled end) end
end
function setSaver() run({ "powerprofilesctl", "set", "power-saver" }, function() powerProfile = "power-saver" end) end
function setBalanced() run({ "powerprofilesctl", "set", "balanced" }, function() powerProfile = "balanced" end) end
function clearActive() run({ "noctalia", "msg", "notification-clear-active" }) end
function clearHistory() run({ "noctalia", "msg", "notification-clear-history" }) end
function previousMonth() monthOffset = monthOffset - 1; render() end
function nextMonth() monthOffset = monthOffset + 1; render() end

noctalia.setUpdateInterval(1000)
render()
