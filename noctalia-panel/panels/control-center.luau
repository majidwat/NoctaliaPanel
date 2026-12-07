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
  local props = {
    gap = theme.gap or 10,
    padding = theme.padding or 14,
    fill = theme.card or "surface_container/0.84",
    border = theme.border or "outline_variant/0.30",
    borderWidth = 1,
    radius = theme.cardRadius or 18,
  }
  if extra then for k, v in pairs(extra) do props[k] = v end end
  return ui.column(props, children)
end

local function iosTile(glyph, title, subtitle, active, handler)
  return ui.column({
    flexGrow = 1,
    minHeight = 94,
    padding = 12,
    gap = 8,
    fill = active and (theme.accent or "primary") or (theme.card or "surface_container_high"),
    border = theme.border or "outline_variant/0.30",
    borderWidth = 1,
    radius = 19,
    onClick = handler,
  }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({
        width = 34,
        height = 34,
        radius = 17,
        fill = active and "#FFFFFF24" or (theme.panel or "surface_container"),
        align = "center",
        justify = "center",
      }, {
        ui.glyph({
          name = glyph,
          size = 19,
          color = active and "#FFFFFFFF" or (theme.text or "on_surface"),
        }),
      }),
      ui.glyph({
        name = "chevron-right",
        size = 13,
        color = active and "#FFFFFFAA" or (theme.muted or "secondary"),
      }),
    }),
    ui.column({ gap = 2 }, {
      ui.label({
        text = title,
        fontSize = (theme.fontSize or 12) + 1,
        fontWeight = "bold",
        color = active and "#FFFFFFFF" or (theme.text or "on_surface"),
        maxLines = 1,
      }),
      ui.label({
        text = subtitle,
        fontSize = math.max(8, (theme.fontSize or 12) - 2),
        color = active and "#FFFFFFCC" or (theme.muted or "secondary"),
        maxLines = 1,
      }),
    }),
  })
end

local function connectivityCard()
  return ui.column({ gap = 8 }, {
    ui.row({ gap = 8 }, {
      iosTile("wifi", "Wi-Fi", wifiStatus, wifiOn, "toggleWifiPower"),
      iosTile("bluetooth", "Bluetooth", bluetoothStatus, bluetoothOn, "toggleBluetoothPower"),
    }),
    ui.row({ gap = 8 }, {
      iosTile("moon", "Focus", dndOn and "Do Not Disturb" or "Off", dndOn, "toggleFocus"),
      iosTile("zap", "Power mode", powerProfile, powerProfile == "power-saver", "cyclePowerMode"),
    }),
    ui.row({ justify = "end" }, {
      ui.button({
        text = "Connection details",
        glyph = "sliders-horizontal",
        variant = "ghost",
        controlSize = "sm",
        onClick = "openConnectionSettings",
      }),
    }),
  })
end

local function mediaCard()
  local title = mediaTitle ~= "" and mediaTitle or "Not Playing"
  local artist = mediaArtist ~= "" and mediaArtist or "Your media will appear here"
  return card({
    ui.row({ align = "center", gap = 11 }, {
      ui.column({
        width = 48,
        height = 48,
        radius = 12,
        fill = theme.panel or "surface_container",
        align = "center",
        justify = "center",
      }, {
        ui.glyph({ name = "music", size = 22, color = theme.accent or "primary" }),
      }),
      ui.column({ gap = 3, flexGrow = 1 }, {
        ui.label({ text = title, fontSize = theme.fontSize or 12, fontWeight = "bold", color = theme.text or "on_surface", maxLines = 1 }),
        ui.label({ text = artist, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
      }),
      ui.glyph({ name = "airplay", size = 18, color = theme.muted or "secondary" }),
    }),
    ui.row({ align = "center", justify = "center", gap = 24 }, {
      ui.button({ glyph = "player-skip-back", variant = "ghost", controlSize = "lg", enabled = hasPlayerctl, onClick = "mediaPrevious" }),
      ui.button({ glyph = mediaStatus == "Playing" and "player-pause" or "player-play", variant = "secondary", controlSize = "lg", enabled = hasPlayerctl, onClick = "mediaPlayPause" }),
      ui.button({ glyph = "player-skip-forward", variant = "ghost", controlSize = "lg", enabled = hasPlayerctl, onClick = "mediaNext" }),
    }),
  }, { padding = 13, radius = 20 })
end

local function verticalSliderTile(glyph, title, value, callback, lowGlyph, highGlyph)
  return ui.column({
    width = 174,
    height = 190,
    padding = 12,
    gap = 7,
    align = "center",
    justify = "space_between",
    fill = theme.card or "surface_container_high",
    border = theme.border or "outline_variant/0.30",
    borderWidth = 1,
    radius = 22,
  }, {
    ui.glyph({ name = glyph, size = 18, color = theme.text or "on_surface" }),
    ui.column({
      width = 42,
      height = 122,
      align = "center",
      justify = "center",
    }, {
      ui.slider({
        min = 0,
        max = 100,
        step = 1,
        value = value,
        width = 122,
        height = 38,
        rotation = 270,
        controlSize = "sm",
        onChange = callback,
        onDragEnd = callback,
      }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.glyph({ name = lowGlyph, size = 13, color = theme.muted or "secondary" }),
      ui.label({ text = tostring(value) .. "%", fontSize = 10, color = theme.muted or "secondary" }),
      ui.glyph({ name = highGlyph, size = 13, color = theme.muted or "secondary" }),
    }),
  })
end

local function statusFooter()
  local batteryText = batteryAvailable and batteryStatus or "Unavailable"
  return ui.row({ gap = 8 }, {
    card({
      ui.row({ align = "center", gap = 9 }, {
        ui.glyph({ name = "battery-full", size = 21, color = batteryAvailable and (batteryPercent <= 20 and "#F87171" or (theme.accent or "primary")) or (theme.muted or "secondary") }),
        ui.column({ gap = 2, flexGrow = 1 }, {
          ui.label({ text = "Battery", fontSize = 11, fontWeight = "bold", color = theme.text or "on_surface" }),
          ui.label({ text = batteryText, fontSize = 9, color = theme.muted or "secondary", maxLines = 1 }),
        }),
        ui.label({ text = batteryAvailable and (tostring(batteryPercent) .. "%") or "—", fontSize = 12, fontWeight = "bold", color = theme.text or "on_surface" }),
      }),
    }, { flexGrow = 1, padding = 11, radius = 17 }),
    card({
      ui.row({ align = "center", gap = 8 }, {
        ui.glyph({ name = "bell", size = 19, color = theme.muted or "secondary" }),
        ui.column({ gap = 2, flexGrow = 1 }, {
          ui.label({ text = "Notifications", fontSize = 11, fontWeight = "bold", color = theme.text or "on_surface" }),
          ui.label({ text = dndOn and "Focus is on" or "Manage alerts", fontSize = 9, color = theme.muted or "secondary" }),
        }),
        ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", tooltip = "Clear active notifications", onClick = "clearActive" }),
      }),
    }, { flexGrow = 1, padding = 11, radius = 17 }),
  })
end

function render()
  theme = noctalia.state.get("theme") or theme
  local content = {
    connectivityCard(),
  }
  if noctalia.getConfig("show_media_controls") ~= false then
    table.insert(content, mediaCard())
  end
  table.insert(content, ui.row({ gap = 9, align = "center", justify = "center" }, {
    verticalSliderTile("sun", "Brightness", brightness, "setBrightness", "sun-dim", "sun"),
    verticalSliderTile("volume-2", "Sound", volume, "setVolume", "volume-1", "volume-2"),
  }))
  table.insert(content, statusFooter())

  panel.render(ui.column({
    gap = 11,
    padding = 14,
    fill = theme.panel or "surface_container/0.94",
    radius = theme.panelRadius or 26,
    flexGrow = 1,
  }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 1 }, {
        ui.label({ text = "Control Center", fontSize = theme.titleSize or 18, fontWeight = "bold", color = theme.text or "on_surface" }),
        ui.label({ text = "Quick controls", fontSize = 10, color = theme.muted or "secondary" }),
      }),
      ui.row({ gap = 4, align = "center" }, {
        ui.button({ glyph = "settings", variant = "ghost", controlSize = "sm", tooltip = "Theme Studio", onClick = "openThemeStudio" }),
        ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", tooltip = "Close Control Center", onClick = "closeControlCenter" }),
      }),
    }),
    ui.scroll({ gap = 11, flexGrow = 1 }, content),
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

function toggleWifiPower()
  setWifi(not wifiOn)
end

function toggleBluetoothPower()
  setBluetooth(not bluetoothOn)
end

function toggleFocus()
  setDnd(not dndOn)
end

function cyclePowerMode()
  if powerProfile == "power-saver" then
    setBalanced()
  else
    setSaver()
  end
end

function openConnectionSettings()
  noctalia.togglePanel("majidwat/noctalia-panel:connection-settings")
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
