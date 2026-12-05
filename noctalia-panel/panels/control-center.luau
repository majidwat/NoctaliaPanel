local wifiStatus = "Checking Wi-Fi…"
local bluetoothStatus = "Checking Bluetooth…"
local outputStatus = "Reading audio…"
local batteryStatus = "Reading battery…"
local powerProfile = "balanced"
local brightnessStatus = "Reading brightness…"
local dndStatus = "Checking Do Not Disturb…"
local ssid = ""
local password = ""
local networks = "Use Scan Wi-Fi to find nearby networks."
local bluetoothDevices = "Use Scan Bluetooth to list paired devices."
local deviceAddress = ""
local monthOffset = 0

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    callback({ exitCode = 127, stdout = "", stderr = argv[1] .. " is not installed." })
    return
  end
  noctalia.runAsync(argv, function(result)
    if callback then callback(result) end
    render()
  end)
end

local function section(title, subtitle, children)
  local content = {
    ui.label({ text = title, fontSize = 14, fontWeight = "bold" }),
  }
  if subtitle and subtitle ~= "" then
    table.insert(content, ui.label({ text = subtitle, color = "secondary", fontSize = 11 }))
  end
  for _, child in ipairs(children) do table.insert(content, child) end
  return ui.column({ gap = 9, padding = 13, fill = "surface_container", radius = 16 }, content)
end

local function tile(title, value, glyph, action)
  return ui.column({ gap = 4, padding = 11, fill = "surface_container_high", radius = 12, flexGrow = 1, onClick = action }, {
    ui.row({ align = "center", gap = 7 }, {
      ui.glyph({ name = glyph, size = 17 }),
      ui.label({ text = title, fontWeight = "bold" }),
    }),
    ui.label({ text = value, color = "secondary", fontSize = 11 }),
  })
end

local function calendarText()
  local now = os.date("*t")
  local first = os.time({ year = now.year, month = now.month + monthOffset, day = 1, hour = 12 })
  return os.date("%B %Y", first), os.date("%A, %d %B %Y")
end

function render()
  local monthName, today = calendarText()
  panel.render(ui.column({ gap = 10, padding = 14 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        ui.label({ text = "Control Center", fontSize = 21, fontWeight = "bold" }),
        ui.label({ text = os.date("%A, %d %B"), color = "secondary", fontSize = 11 }),
      }),
      ui.button({ glyph = "refresh-cw", variant = "ghost", tooltip = "Refresh all controls", onClick = "refreshAll" }),
    }),
    ui.scroll({ flexGrow = 1, gap = 10 }, {
      section("Connectivity", "Network and nearby devices", {
        ui.row({ gap = 8 }, {
          tile("Wi-Fi", wifiStatus, "wifi", "toggleWifi"),
          tile("Bluetooth", bluetoothStatus, "bluetooth", "toggleBluetooth"),
        }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Scan Wi-Fi", glyph = "refresh-cw", onClick = "scanWifi" }),
          ui.button({ text = "Scan Bluetooth", glyph = "radar", onClick = "scanBluetooth" }),
        }),
        ui.input({ value = ssid, placeholder = "Wi-Fi network name", onChange = "setSSID" }),
        ui.input({ value = password, placeholder = "Wi-Fi password", password = true, onChange = "setPassword" }),
        ui.button({ text = "Connect to Wi-Fi", variant = "primary", onClick = "connectWifi" }),
        ui.label({ text = networks, color = "secondary", fontSize = 11 }),
        ui.separator({}),
        ui.label({ text = "Bluetooth devices", fontWeight = "bold" }),
        ui.label({ text = bluetoothDevices, color = "secondary", fontSize = 11 }),
        ui.input({ value = deviceAddress, placeholder = "Device address", onChange = "setDeviceAddress" }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Connect device", onClick = "connectBluetooth" }),
          ui.button({ text = "Disconnect", onClick = "disconnectBluetooth" }),
        }),
      }),
      section("Sound", outputStatus, {
        ui.row({ gap = 8 }, {
          ui.button({ text = "−", onClick = "volumeDown" }),
          ui.button({ text = "Mute", onClick = "volumeMute" }),
          ui.button({ text = "+", onClick = "volumeUp" }),
        }),
      }),
      section("Display", brightnessStatus, {
        ui.row({ gap = 8 }, {
          ui.button({ text = "Dim", onClick = "brightnessDown" }),
          ui.button({ text = "Brighter", onClick = "brightnessUp" }),
        }),
      }),
      section("Battery", batteryStatus, {
        ui.label({ text = "Power profile: " .. powerProfile, color = "secondary" }),
        ui.row({ gap = 6 }, {
          ui.button({ text = "Low Power", onClick = "setSaver" }),
          ui.button({ text = "Balanced", onClick = "setBalanced" }),
          ui.button({ text = "Performance", onClick = "setPerformance" }),
        }),
      }),
      section("Focus", dndStatus, {
        ui.button({ text = "Toggle Do Not Disturb", variant = "primary", onClick = "toggleDnd" }),
        ui.row({ gap = 8 }, {
          ui.button({ text = "Clear notifications", onClick = "clearActive" }),
          ui.button({ text = "Clear history", onClick = "clearHistory" }),
        }),
      }),
      section("Date & Calendar", monthName, {
        ui.row({ align = "center", justify = "space_between" }, {
          ui.button({ text = "‹", variant = "ghost", onClick = "previousMonth" }),
          ui.label({ text = today, fontSize = 12 }),
          ui.button({ text = "›", variant = "ghost", onClick = "nextMonth" }),
        }),
        ui.label({ text = os.date("%H:%M:%S"), fontSize = 26, fontWeight = "bold", textAlign = "center" }),
        ui.button({ text = "Today", onClick = "goToday" }),
      }),
    }),
  }))
end

function refreshAll()
  run({ "nmcli", "-t", "-f", "WIFI,STATE", "general" }, function(r)
    wifiStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", ""):gsub(":", " · ") or "Wi-Fi unavailable"
  end)
  run({ "bluetoothctl", "show" }, function(r)
    bluetoothStatus = r.exitCode == 0 and (r.stdout:match("Powered:%s*(%S+)") or "Available") or "Bluetooth unavailable"
  end)
  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" }, function(r)
    outputStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "Audio unavailable"
  end)
  run({ "upower", "-i", "/org/freedesktop/UPower/devices/DisplayDevice" }, function(r)
    batteryStatus = r.exitCode == 0 and (r.stdout:match("percentage:%s*([^\n]+)") or r.stdout:match("state:%s*([^\n]+)") or "Battery available") or "Battery unavailable"
  end)
  run({ "powerprofilesctl", "get" }, function(r)
    if r.exitCode == 0 then powerProfile = r.stdout:gsub("%s+$", "") end
  end)
  run({ "brightnessctl", "-m" }, function(r)
    brightnessStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "Brightness unavailable"
  end)
  run({ "noctalia", "msg", "notification-dnd-status" }, function(r)
    dndStatus = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "DND status unavailable"
  end)
end

function update()
  render()
end
function onOpen()
  refreshAll()
end

function toggleWifi()
  run({ "nmcli", "-t", "-f", "WIFI", "radio" }, function(r)
    local enabled = r.stdout:lower():find("enabled", 1, true) ~= nil
    run({ "nmcli", "radio", "wifi", enabled and "off" or "on" }, function()
      refreshAll()
    end)
  end)
end
function toggleBluetooth()
  local powered = bluetoothStatus:lower():find("yes", 1, true) ~= nil or bluetoothStatus:lower():find("on", 1, true) ~= nil
  run({ "bluetoothctl", "power", powered and "off" or "on" }, function() refreshAll() end)
end
function scanWifi()
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(r)
    networks = r.exitCode == 0 and (r.stdout:gsub("%s+$", "") ~= "" and r.stdout:gsub("%s+$", "") or "No networks found.") or "Wi-Fi scan failed"
  end)
end
function scanBluetooth()
  run({ "bluetoothctl", "devices" }, function(r)
    bluetoothDevices = r.exitCode == 0 and (r.stdout:gsub("%s+$", "") ~= "" and r.stdout:gsub("%s+$", "") or "No paired devices.") or "Could not list devices"
  end)
end
function setSSID(value) ssid = value end
function setPassword(value) password = value end
function setDeviceAddress(value) deviceAddress = value end
function connectBluetooth()
  if deviceAddress == "" then bluetoothStatus = "Enter a device address"; render(); return end
  run({ "bluetoothctl", "connect", deviceAddress }, function(r)
    bluetoothStatus = r.exitCode == 0 and "Device connected" or "Connection failed"
  end)
end
function disconnectBluetooth()
  if deviceAddress == "" then bluetoothStatus = "Enter a device address"; render(); return end
  run({ "bluetoothctl", "disconnect", deviceAddress }, function(r)
    bluetoothStatus = r.exitCode == 0 and "Device disconnected" or "Disconnect failed"
  end)
end
function connectWifi()
  if ssid == "" then wifiStatus = "Enter a network name"; render(); return end
  local args = { "nmcli", "device", "wifi", "connect", ssid }
  if password ~= "" then table.insert(args, "password"); table.insert(args, password) end
  run(args, function(r)
    wifiStatus = r.exitCode == 0 and ("Connected · " .. ssid) or "Connection failed"
    if r.exitCode == 0 then password = "" end
  end)
end
function volumeDown() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-" }, function() refreshAll() end) end
function volumeUp() run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+" }, function() refreshAll() end) end
function volumeMute() run({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle" }, function() refreshAll() end) end
function brightnessDown() run({ "brightnessctl", "set", "5%-" }, function() refreshAll() end) end
function brightnessUp() run({ "brightnessctl", "set", "5%+" }, function() refreshAll() end) end
function setSaver() run({ "powerprofilesctl", "set", "power-saver" }, function() refreshAll() end) end
function setBalanced() run({ "powerprofilesctl", "set", "balanced" }, function() refreshAll() end) end
function setPerformance() run({ "powerprofilesctl", "set", "performance" }, function() refreshAll() end) end
function toggleDnd() run({ "noctalia", "msg", "notification-dnd-toggle" }, function() refreshAll() end) end
function clearActive() run({ "noctalia", "msg", "notification-clear-active" }, function() refreshAll() end) end
function clearHistory() run({ "noctalia", "msg", "notification-clear-history" }, function() refreshAll() end) end
function previousMonth() monthOffset = monthOffset - 1; render() end
function nextMonth() monthOffset = monthOffset + 1; render() end
function goToday() monthOffset = 0; render() end

noctalia.setUpdateInterval(1000)
render()
