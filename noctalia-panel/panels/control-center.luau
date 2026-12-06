local wifiOn = false
local bluetoothOn = false
local dndOn = false
local wifiStatus = "Checking…"
local bluetoothStatus = "Checking…"
local outputStatus = "—"
local batteryStatus = "—"
local batteryPercent = 0
local batteryAvailable = false
local powerProfile = "balanced"
local brightness = 50
local volume = 50
local ssid = ""
local password = ""
local networks = ""
local deviceAddress = ""
local bluetoothDevices = ""
local wifiExpanded = false
local bluetoothExpanded = false
local hasPlayerctl = false
local mediaTitle = ""
local mediaArtist = ""
local mediaStatus = ""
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

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    if callback then
      callback({ exitCode = 127, stdout = "", stderr = argv[1] .. " is not installed." })
    end
    render()
    return
  end
  noctalia.runAsync(argv, function(result)
    if callback then callback(result) end
    render()
  end)
end

local function card(children, extra)
  local props = { gap = theme.gap or 10, padding = theme.padding or 14, fill = theme.card or "surface_container/0.84", border = theme.border or "outline_variant/0.30", borderWidth = 1, radius = theme.cardRadius or 18 }
  if extra then for k, v in pairs(extra) do props[k] = v end end
  return ui.column(props, children)
end

local function iconBadge(glyph, active)
  return ui.column({ width = (theme.iconSize or 18) * 2, height = (theme.iconSize or 18) * 2, radius = theme.iconSize or 18, fill = active and (theme.accent or "primary") or (theme.card or "surface_container_high"), align = "center", justify = "center" }, {
    themedGlyph({ name = glyph, size = theme.iconSize or 17, color = active and "on_primary" or (theme.text or "on_surface") }),
  })
end

local function settingRow(glyph, title, status, checked, callback)
  return ui.row({ gap = 10, align = "center" }, {
    iconBadge(glyph, checked),
    ui.column({ gap = 2, flexGrow = 1 }, {
      themedLabel({ text = title, fontSize = (theme.fontSize or 12) + 1, fontWeight = "bold", maxLines = 1 }),
      themedLabel({ text = status, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
    }),
    ui.toggle({ checked = checked, onChange = callback }),
  })
end

local function connectivityCard()
  local children = {
    themedLabel({ text = "Connectivity", fontSize = theme.fontSize or 12, fontWeight = "bold", color = theme.muted or "secondary" }),
    settingRow("wifi", "Wi-Fi", wifiStatus, wifiOn, "setWifi"),
    ui.row({ justify = "end" }, {
      ui.button({ text = wifiExpanded and "Hide" or "Details", glyph = wifiExpanded and "chevron-up" or "chevron-down", variant = "ghost", controlSize = "sm", onClick = "toggleWifiDetails" }),
    }),
  }
  if wifiExpanded then
    table.insert(children, ui.button({ text = "Scan networks", glyph = "radar", variant = "secondary", controlSize = "sm", onClick = "scanWifi" }))
    if networks ~= "" then table.insert(children, themedLabel({ text = networks, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 4 })) end
    table.insert(children, ui.input({ value = ssid, placeholder = "Network name", controlSize = "sm", onChange = "setSSID" }))
    table.insert(children, ui.input({ value = password, placeholder = "Password", password = true, controlSize = "sm", onChange = "setPassword" }))
    table.insert(children, ui.button({ text = "Join network", variant = "primary", controlSize = "sm", onClick = "connectWifi" }))
  end
  table.insert(children, ui.separator({ color = "outline_variant/0.45" }))
  table.insert(children, settingRow("bluetooth", "Bluetooth", bluetoothStatus, bluetoothOn, "setBluetooth"))
  table.insert(children, ui.row({ justify = "end" }, {
    ui.button({ text = bluetoothExpanded and "Hide" or "Details", glyph = bluetoothExpanded and "chevron-up" or "chevron-down", variant = "ghost", controlSize = "sm", onClick = "toggleBluetoothDetails" }),
  }))
  if bluetoothExpanded then
    table.insert(children, ui.button({ text = "Find devices", glyph = "bluetooth-searching", variant = "secondary", controlSize = "sm", onClick = "scanBluetooth" }))
    if bluetoothDevices ~= "" then table.insert(children, themedLabel({ text = bluetoothDevices, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 4 })) end
    table.insert(children, ui.input({ value = deviceAddress, placeholder = "Device address", controlSize = "sm", onChange = "setDeviceAddress" }))
    table.insert(children, ui.row({ gap = 6 }, {
      ui.button({ text = "Connect", controlSize = "sm", onClick = "connectBluetooth" }),
      ui.button({ text = "Disconnect", variant = "ghost", controlSize = "sm", onClick = "disconnectBluetooth" }),
    }))
  end
  return card(children, { flexGrow = 1 })
end

local function focusCard()
  return card({
    ui.row({ align = "center", gap = 9 }, {
      iconBadge("moon", dndOn),
      ui.column({ gap = 2, flexGrow = 1 }, {
        themedLabel({ text = "Focus", fontSize = (theme.fontSize or 12) + 1, fontWeight = "bold", maxLines = 1 }),
        themedLabel({ text = dndOn and "Do Not Disturb" or "Off", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
      }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = "Do Not Disturb", fontSize = math.max(9, (theme.fontSize or 12) - 1), color = theme.muted or "secondary" }),
      ui.toggle({ checked = dndOn, onChange = "setDnd" }),
    }),
    ui.separator({ color = "outline_variant/0.45" }),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = "Notifications", fontSize = math.max(9, (theme.fontSize or 12) - 1), color = theme.muted or "secondary" }),
      ui.button({ glyph = "bell-off", text = "Clear", variant = "ghost", controlSize = "sm", onClick = "clearActive" }),
    }),
  })
end

local function statusCards()
  local batteryChildren = {
    ui.row({ align = "center", gap = 10 }, {
      iconBadge("battery-full", batteryAvailable and batteryPercent > 20),
      ui.column({ gap = 2, flexGrow = 1 }, {
        themedLabel({ text = "Battery", fontSize = theme.fontSize or 12, fontWeight = "bold" }),
        themedLabel({ text = batteryAvailable and batteryStatus or "Unavailable", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
      }),
    }),
  }
  if batteryAvailable then
    table.insert(batteryChildren, ui.row({ align = "center", gap = 8 }, {
      ui.column({ flexGrow = 1, height = 6, radius = 3, fill = "surface_variant" }, {
        ui.column({ width = tostring(batteryPercent) .. "%", height = 6, radius = 3, fill = "primary" }, {}),
      }),
      themedLabel({ text = tostring(batteryPercent) .. "%", fontSize = math.max(9, (theme.fontSize or 12) - 1), fontWeight = "bold" }),
    }))
  end
  return ui.row({ gap = 9 }, {
    card(batteryChildren, { flexGrow = 1 }),
    card({
      themedLabel({ text = "Power Mode", fontSize = theme.fontSize or 12, fontWeight = "bold" }),
      themedLabel({ text = powerProfile, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
      ui.row({ gap = 6 }, {
        ui.button({ text = "Saver", controlSize = "sm", variant = powerProfile == "power-saver" and "primary" or "secondary", onClick = "setSaver" }),
        ui.button({ text = "Balanced", controlSize = "sm", variant = powerProfile == "balanced" and "primary" or "secondary", onClick = "setBalanced" }),
      }),
    }, { flexGrow = 1 }),
  })
end

local function sliderCard(title, leftGlyph, rightGlyph, value, onChange, subtitle)
  return card({
    themedLabel({ text = title, fontSize = math.max(9, (theme.fontSize or 12) - 1), fontWeight = "bold", color = theme.muted or "secondary" }),
    ui.row({ align = "center", gap = 9 }, {
      themedGlyph({ name = leftGlyph, size = theme.iconSize or 17, color = theme.muted or "secondary" }),
      ui.slider({
        min = 0,
        max = 100,
        step = 1,
        value = value,
        flexGrow = 1,
        onChange = onChange,
      }),
      themedGlyph({ name = rightGlyph, size = theme.iconSize or 17, color = theme.muted or "secondary" }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = subtitle, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }),
      themedLabel({ text = tostring(value) .. "%", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }),
    }),
  })
end

local function mediaCard()
  if noctalia.getConfig("show_media_controls") == false or not hasPlayerctl or (mediaTitle == "" and mediaArtist == "") then return nil end
  return card({
    ui.row({ align = "center", gap = 10 }, {
      iconBadge("music", true),
      ui.column({ gap = 2, flexGrow = 1 }, {
        themedLabel({ text = mediaTitle ~= "" and mediaTitle or "Now Playing", fontSize = theme.fontSize or 12, fontWeight = "bold", maxLines = 1 }),
        themedLabel({ text = mediaArtist, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
      }),
      ui.button({ glyph = "player-skip-back", variant = "ghost", tooltip = "Previous", onClick = "mediaPrevious" }),
      ui.button({
        glyph = mediaStatus == "Playing" and "player-pause" or "player-play",
        variant = "ghost",
        tooltip = "Play / Pause",
        onClick = "mediaPlayPause",
      }),
      ui.button({ glyph = "player-skip-forward", variant = "ghost", tooltip = "Next", onClick = "mediaNext" }),
    }),
  })
end

function render()
  theme = noctalia.state.get("theme") or theme
  local sections = {
    connectivity = connectivityCard(),
    focus = focusCard(),
    status = statusCards(),
    brightness = sliderCard("Display", "sun-dim", "sun", brightness, "setBrightness", "Brightness"),
    sound = sliderCard("Sound", "volume-1", "volume-2", volume, "setVolume", outputStatus),
    media = mediaCard(),
  }
  local content = {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        themedLabel({ text = "Control Center", fontSize = theme.titleSize or 17, fontWeight = "bold", color = theme.text or "on_surface" }),
        themedLabel({ text = "System controls and status", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }),
      }),
      ui.row({ gap = 4, align = "center" }, {
        ui.button({ glyph = "settings", text = "Theme", variant = "ghost", controlSize = "sm", onClick = "openThemeStudio" }),
        ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", tooltip = "Close Control Center", onClick = "closeControlCenter" }),
      }),
    }),
  }
  local order = theme.order or { "connectivity", "focus", "status", "brightness", "sound", "media" }
  local added = {}
  for _, id in ipairs(order) do
    if sections[id] ~= nil and not added[id] then
      table.insert(content, sections[id])
      added[id] = true
    end
  end
  for _, id in ipairs({ "connectivity", "focus", "status", "brightness", "sound", "media" }) do
    if sections[id] ~= nil and not added[id] then table.insert(content, sections[id]) end
  end
  panel.render(ui.column({ gap = theme.gap or 10, padding = theme.padding or 14, fill = theme.panel or "transparent", radius = theme.panelRadius or 0, flexGrow = 1 }, {
    ui.scroll({ gap = theme.gap or 10, flexGrow = 1 }, content),
  }))
end

function refreshAll()
  hasPlayerctl = noctalia.commandExists("playerctl")

  run({ "nmcli", "-t", "-f", "WIFI", "radio" }, function(r)
    wifiOn = r.exitCode == 0 and r.stdout:lower():find("enabled", 1, true) ~= nil
    wifiStatus = wifiOn and "Enabled" or "Off"
  end)

  run({ "nmcli", "-t", "-f", "ACTIVE,SSID", "connection", "show", "--active" }, function(r)
    if r.exitCode == 0 then
      local active = r.stdout:match("yes:([^\n]+)")
      if active and active ~= "" then wifiStatus = active end
    end
  end)

  run({ "bluetoothctl", "show" }, function(r)
    bluetoothOn = r.exitCode == 0 and r.stdout:find("Powered: yes", 1, true) ~= nil
    bluetoothStatus = bluetoothOn and "On" or "Off"
  end)

  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" }, function(r)
    if r.exitCode == 0 then
      local n = tonumber(r.stdout:match("([%d%.]+)"))
      if n then volume = math.floor(math.min(1, n) * 100 + 0.5) end
      outputStatus = r.stdout:find("MUTED", 1, true) and "Muted" or "Output volume"
    end
  end)

  run({ "brightnessctl", "-m" }, function(r)
    if r.exitCode == 0 then
      local n = tonumber(r.stdout:match(",(%d+)%%"))
      if n then brightness = n end
    end
  end)

  run({ "upower", "-i", "/org/freedesktop/UPower/devices/DisplayDevice" }, function(r)
    if r.exitCode == 0 then
      local n = tonumber(r.stdout:match("percentage:%s*(%d+)"))
      if n then batteryPercent = n; batteryAvailable = true else batteryAvailable = false end
      batteryStatus = r.stdout:match("percentage:%s*([^\n]+)") or "Available"
    end
  end)

  run({ "powerprofilesctl", "get" }, function(r)
    if r.exitCode == 0 then powerProfile = r.stdout:gsub("%s+$", "") end
  end)

  run({ "noctalia", "msg", "notification-dnd-status" }, function(r)
    if r.exitCode == 0 then
      local v = r.stdout:lower()
      dndOn = v:find("true", 1, true) ~= nil or v:find("enabled", 1, true) ~= nil
    end
  end)

  if hasPlayerctl then
    run({ "playerctl", "metadata", "--format", "{{title}}|{{artist}}|{{status}}" }, function(r)
      if r.exitCode == 0 then
        mediaTitle, mediaArtist, mediaStatus = r.stdout:match("^([^|]*)|([^|]*)|([^|]*)")
        mediaTitle = mediaTitle or ""
        mediaArtist = mediaArtist or ""
        mediaStatus = mediaStatus or ""
      else
        mediaTitle, mediaArtist, mediaStatus = "", "", ""
      end
    end)
  end
end

function openPluginSettings()
  noctalia.openSettings()
end

function openThemeStudio()
  noctalia.togglePanel("majidwat/noctalia-panel:theme-studio")
end

function closeControlCenter()
  panel.close()
end


function onOpen()
  loadSavedTheme()
  refreshAll()
end

function update()
  render()
end

function toggleWifiDetails()
  wifiExpanded = not wifiExpanded
  render()
end

function toggleBluetoothDetails()
  bluetoothExpanded = not bluetoothExpanded
  render()
end

function setWifi(value)
  local enabled = value == true or value == "true"
  run({ "nmcli", "radio", "wifi", enabled and "on" or "off" }, function()
    wifiOn = enabled
    wifiStatus = enabled and "Turning on…" or "Off"
  end)
end

function setBluetooth(value)
  local enabled = value == true or value == "true"
  run({ "bluetoothctl", "power", enabled and "on" or "off" }, function()
    bluetoothOn = enabled
    bluetoothStatus = enabled and "Turning on…" or "Off"
  end)
end

function scanWifi()
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(r)
    networks = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "Scan failed"
  end)
end

function scanBluetooth()
  run({ "bluetoothctl", "devices" }, function(r)
    bluetoothDevices = r.exitCode == 0 and r.stdout:gsub("%s+$", "") or "No devices found"
  end)
end

function setSSID(value) ssid = value end
function setPassword(value) password = value end
function setDeviceAddress(value) deviceAddress = value end

function connectWifi()
  if ssid == "" then return end
  local args = { "nmcli", "device", "wifi", "connect", ssid }
  if password ~= "" then
    table.insert(args, "password")
    table.insert(args, password)
  end
  run(args, function(r)
    wifiStatus = r.exitCode == 0 and "Connected" or "Connection failed"
    if r.exitCode == 0 then password = "" end
  end)
end

function connectBluetooth()
  if deviceAddress ~= "" then
    run({ "bluetoothctl", "connect", deviceAddress }, function(r)
      bluetoothStatus = r.exitCode == 0 and "Connected" or "Connection failed"
    end)
  end
end

function disconnectBluetooth()
  if deviceAddress ~= "" then
    run({ "bluetoothctl", "disconnect", deviceAddress }, function(r)
      bluetoothStatus = r.exitCode == 0 and "Disconnected" or "Disconnect failed"
    end)
  end
end

function setVolume(value)
  local n = tonumber(value)
  if n then
    volume = math.max(0, math.min(100, n))
    run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", tostring(volume / 100) }, function()
      outputStatus = "Output volume"
    end)
  end
end

function setBrightness(value)
  local n = tonumber(value)
  if n then
    brightness = math.max(0, math.min(100, n))
    run({ "brightnessctl", "set", tostring(brightness) .. "%" })
  end
end

function setDnd(value)
  local enabled = value == true or value == "true"
  if enabled ~= dndOn then
    run({ "noctalia", "msg", "notification-dnd-toggle" }, function()
      dndOn = enabled
    end)
  end
end

function setSaver()
  run({ "powerprofilesctl", "set", "power-saver" }, function()
    powerProfile = "power-saver"
  end)
end

function setBalanced()
  run({ "powerprofilesctl", "set", "balanced" }, function()
    powerProfile = "balanced"
  end)
end

function clearActive()
  run({ "noctalia", "msg", "notification-clear-active" })
end

function mediaPlayPause()
  run({ "playerctl", "play-pause" })
end

function mediaPrevious()
  run({ "playerctl", "previous" })
end

function mediaNext()
  run({ "playerctl", "next" })
end

noctalia.setUpdateInterval(3000)
render()
