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
local micVolume = 50
local micStatus = "Input volume"
local outputMuted = false
local micMuted = false
local audioSinks = {}
local audioSources = {}
local defaultSink = ""
local defaultSource = ""
local wifiNetworks = {}
local selectedWifiSSID = ""
local splitNmcliRow
local bluetoothDeviceList = {}
local selectedBluetoothAddress = ""
local ssid = ""
local password = ""
local passwordInputRevision = 0
local networks = ""
local deviceAddress = ""
local bluetoothDevices = ""
local wifiExpanded = false
local bluetoothExpanded = false
local hasPlayerctl = false
local mediaTitle = ""
local mediaArtist = ""
local mediaStatus = ""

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
  local props = { gap = 10, padding = 14, fill = "surface_container/0.84", border = "outline_variant/0.30", borderWidth = 1, radius = 18 }
  if extra then for k, v in pairs(extra) do props[k] = v end end
  return ui.column(props, children)
end

local function iconBadge(glyph, active)
  return ui.column({ width = 36, height = 36, radius = 18, fill = active and "primary" or "surface_container_high", align = "center", justify = "center" }, {
    ui.glyph({ name = glyph, size = 17, color = active and "on_primary" or "on_surface" }),
  })
end

local function settingRow(glyph, title, status, checked, callback)
  return ui.row({ gap = 10, align = "center" }, {
    iconBadge(glyph, checked),
    ui.column({ gap = 2, flexGrow = 1 }, {
      ui.label({ text = title, fontSize = 13, fontWeight = "bold", maxLines = 1 }),
      ui.label({ text = status, fontSize = 10, color = "secondary", maxLines = 1 }),
    }),
    ui.toggle({ checked = checked, onChange = callback }),
  })
end

local function connectivityCard()
  local children = {
    ui.label({ text = "Connectivity", fontSize = 12, fontWeight = "bold", color = "secondary" }),
    settingRow("wifi", "Wi-Fi", wifiStatus, wifiOn, "setWifi"),
    ui.row({ justify = "end" }, {
      ui.button({ text = wifiExpanded and "Hide" or "Manage", glyph = wifiExpanded and "chevron-up" or "chevron-down", variant = "ghost", controlSize = "sm", onClick = "toggleWifiDetails" }),
    }),
  }

  if wifiExpanded then
    table.insert(children, ui.row({ gap = 6 }, {
      ui.button({ text = "Scan networks", glyph = "radar", variant = "secondary", controlSize = "sm", onClick = "scanWifi" }),
      ui.button({ text = "Disconnect", glyph = "unlink", variant = "ghost", controlSize = "sm", onClick = "disconnectWifi" }),
    }))
    if #wifiNetworks == 0 then
      table.insert(children, ui.label({ text = "Scan to find nearby networks.", fontSize = 10, color = "secondary" }))
    else
      for i, network in ipairs(wifiNetworks) do
        if i > 8 then break end
        local label = network.ssid
        if network.security ~= "" then label = label .. " · " .. network.security end
        label = label .. " · " .. network.signal .. "%"
        table.insert(children, ui.button({
          text = label,
          variant = selectedWifiSSID == network.ssid and "primary" or "ghost",
          controlSize = "sm",
          width = 160,
          contentAlign = "start",
          onClick = function() selectWifiNetwork(network.ssid) end,
        }))
      end
    end
    table.insert(children, ui.input({ key = "wifi-ssid-" .. selectedWifiSSID, value = ssid, placeholder = "Network name", controlSize = "sm", onChange = "setSSID" }))
    table.insert(children, ui.input({ key = "wifi-password-" .. tostring(passwordInputRevision), value = password, placeholder = "Password (if required)", password = true, controlSize = "sm", onChange = "setPassword" }))
    table.insert(children, ui.row({ gap = 6 }, {
      ui.button({ text = "Connect", glyph = "wifi", variant = "primary", controlSize = "sm", onClick = "connectWifi" }),
      ui.button({ text = "Forget saved", glyph = "trash-2", variant = "ghost", controlSize = "sm", onClick = "forgetWifi" }),
    }))
  end

  table.insert(children, ui.separator({ color = "outline_variant/0.45" }))
  table.insert(children, settingRow("bluetooth", "Bluetooth", bluetoothStatus, bluetoothOn, "setBluetooth"))
  table.insert(children, ui.row({ justify = "end" }, {
    ui.button({ text = bluetoothExpanded and "Hide" or "Manage", glyph = bluetoothExpanded and "chevron-up" or "chevron-down", variant = "ghost", controlSize = "sm", onClick = "toggleBluetoothDetails" }),
  }))

  if bluetoothExpanded then
    table.insert(children, ui.button({ text = "Scan for devices", glyph = "bluetooth-searching", variant = "secondary", controlSize = "sm", onClick = "scanBluetooth" }))
    if #bluetoothDeviceList == 0 then
      table.insert(children, ui.label({ text = "Scan to discover nearby devices.", fontSize = 10, color = "secondary" }))
    else
      for i, device in ipairs(bluetoothDeviceList) do
        if i > 8 then break end
        table.insert(children, ui.button({
          text = device.name .. " · " .. device.address,
          variant = selectedBluetoothAddress == device.address and "primary" or "ghost",
          controlSize = "sm",
          width = 160,
          contentAlign = "start",
          onClick = function() selectBluetoothDevice(device.address) end,
        }))
      end
    end
    table.insert(children, ui.row({ gap = 6 }, {
      ui.button({ text = "Pair", glyph = "link", controlSize = "sm", onClick = "pairBluetooth" }),
      ui.button({ text = "Connect", controlSize = "sm", onClick = "connectBluetooth" }),
      ui.button({ text = "Disconnect", variant = "ghost", controlSize = "sm", onClick = "disconnectBluetooth" }),
    }))
    table.insert(children, ui.button({ text = "Forget device", glyph = "trash-2", variant = "ghost", controlSize = "sm", onClick = "forgetBluetooth" }))
  end

  return card(children, { flexGrow = 1 })
end

local function focusCard()
  return card({
    ui.row({ align = "center", gap = 9 }, {
      iconBadge("moon", dndOn),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = "Focus", fontSize = 13, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = dndOn and "Do Not Disturb" or "Off", fontSize = 10, color = "secondary", maxLines = 1 }),
      }),
    }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Do Not Disturb", fontSize = 11, color = "secondary" }),
      ui.toggle({ checked = dndOn, onChange = "setDnd" }),
    }),
    ui.separator({ color = "outline_variant/0.45" }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Notifications", fontSize = 11, color = "secondary" }),
      ui.button({ glyph = "bell-off", text = "Clear", variant = "ghost", controlSize = "sm", onClick = "clearActive" }),
    }),
  })
end

local function statusCards()
  local batteryChildren = {
    ui.row({ align = "center", gap = 10 }, {
      iconBadge("battery-full", batteryAvailable and batteryPercent > 20),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = "Battery", fontSize = 12, fontWeight = "bold" }),
        ui.label({ text = batteryAvailable and batteryStatus or "Unavailable", fontSize = 10, color = "secondary", maxLines = 1 }),
      }),
    }),
  }
  if batteryAvailable then
    table.insert(batteryChildren, ui.row({ align = "center", gap = 8 }, {
      ui.column({ flexGrow = 1, height = 6, radius = 3, fill = "surface_variant" }, {
        ui.column({ width = tostring(batteryPercent) .. "%", height = 6, radius = 3, fill = "primary" }, {}),
      }),
      ui.label({ text = tostring(batteryPercent) .. "%", fontSize = 11, fontWeight = "bold" }),
    }))
  end
  return ui.row({ gap = 9 }, {
    card(batteryChildren, { flexGrow = 1 }),
    card({
      ui.label({ text = "Power Mode", fontSize = 12, fontWeight = "bold" }),
      ui.label({ text = powerProfile, fontSize = 10, color = "secondary", maxLines = 1 }),
      ui.row({ gap = 6 }, {
        ui.button({ text = "Saver", controlSize = "sm", variant = powerProfile == "power-saver" and "primary" or "secondary", onClick = "setSaver" }),
        ui.button({ text = "Balanced", controlSize = "sm", variant = powerProfile == "balanced" and "primary" or "secondary", onClick = "setBalanced" }),
      }),
    }, { flexGrow = 1 }),
  })
end

local function audioCard()
  local sinkNames = {}
  local sourceNames = {}
  local sinkIndex = 0
  local sourceIndex = 0
  for i, device in ipairs(audioSinks) do
    table.insert(sinkNames, device.description)
    if device.name == defaultSink then sinkIndex = i - 1 end
  end
  for i, device in ipairs(audioSources) do
    table.insert(sourceNames, device.description)
    if device.name == defaultSource then sourceIndex = i - 1 end
  end

  return card({
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Audio", fontSize = 12, fontWeight = "bold", color = "secondary" }),
      ui.button({ glyph = "refresh-cw", variant = "ghost", controlSize = "sm", tooltip = "Refresh audio devices", onClick = "refreshAudioDevices" }),
    }),
    ui.label({ text = "Output device", fontSize = 10, color = "secondary" }),
    ui.select({ options = #sinkNames > 0 and sinkNames or { "No output devices" }, selectedIndex = sinkIndex, enabled = #sinkNames > 0, controlSize = "sm", onChange = "setOutputDevice" }),
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "volume-2", size = 17, color = "secondary" }),
      ui.slider({ min = 0, max = 100, step = 1, value = volume, flexGrow = 1, enabled = #audioSinks > 0, onChange = "setVolume" }),
      ui.label({ text = tostring(volume) .. "%", fontSize = 10, color = "secondary" }),
      ui.button({ glyph = outputMuted and "volume-x" or "volume-1", variant = outputMuted and "primary" or "ghost", controlSize = "sm", tooltip = "Toggle output mute", enabled = #audioSinks > 0, onClick = "toggleOutputMute" }),
    }),
    ui.separator({ color = "outline_variant/0.45" }),
    ui.label({ text = "Input device", fontSize = 10, color = "secondary" }),
    ui.select({ options = #sourceNames > 0 and sourceNames or { "No input devices" }, selectedIndex = sourceIndex, enabled = #sourceNames > 0, controlSize = "sm", onChange = "setInputDevice" }),
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "mic", size = 17, color = "secondary" }),
      ui.slider({ min = 0, max = 100, step = 1, value = micVolume, flexGrow = 1, enabled = #audioSources > 0, onChange = "setMicVolume" }),
      ui.label({ text = tostring(micVolume) .. "%", fontSize = 10, color = "secondary" }),
      ui.button({ glyph = micMuted and "mic-off" or "mic", variant = micMuted and "primary" or "ghost", controlSize = "sm", tooltip = "Toggle microphone mute", enabled = #audioSources > 0, onClick = "toggleMicMute" }),
    }),
    ui.label({ text = outputStatus .. " · " .. micStatus, fontSize = 9, color = "secondary", maxLines = 1 }),
  })
end

local function mediaCard()
  if not hasPlayerctl or (mediaTitle == "" and mediaArtist == "") then return nil end
  return card({
    ui.row({ align = "center", gap = 10 }, {
      iconBadge("music", true),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = mediaTitle ~= "" and mediaTitle or "Now Playing", fontSize = 12, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = mediaArtist, fontSize = 10, color = "secondary", maxLines = 1 }),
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
  local topGrid = ui.row({ gap = 10, align = "stretch" }, {
    connectivityCard(),
    ui.column({ gap = 10, flexGrow = 1 }, { focusCard() }),
  })
  local content = {
    topGrid,
    statusCards(),
    sliderCard("Display", "sun-dim", "sun", brightness, "setBrightness", "Brightness"),
    audioCard(),
  }
  local media = mediaCard()
  if media then table.insert(content, media) end
  panel.render(ui.column({ gap = 10, padding = 14, flexGrow = 1 }, {
    ui.scroll({ gap = 10, flexGrow = 1 }, content),
  }))
end

local function parsePactlDevices(output, sectionName)
  local devices = {}
  local current = nil
  local function flush()
    if current and current.name then
      table.insert(devices, {
        name = current.name,
        description = current.description or current.name,
      })
    end
  end

  for line in output:gmatch("[^\n]+") do
    if line:match("^" .. sectionName .. "%s+#%d+") then
      flush()
      current = {}
    elseif current then
      local name = line:match("^%s*Name:%s*(%S+)")
      local description = line:match("^%s*Description:%s*(.-)%s*$")
      if name then current.name = name end
      if description and description ~= "" then current.description = description end
    end
  end
  flush()
  return devices
end

function refreshAudioDevices()
  if not noctalia.commandExists("pactl") then
    audioSinks = {}
    audioSources = {}
    outputStatus = "pactl unavailable"
    micStatus = "pactl unavailable"
    return
  end
  run({ "pactl", "list", "sinks" }, function(r)
    audioSinks = r.exitCode == 0 and parsePactlDevices(r.stdout, "Sink") or {}
  end)
  run({ "pactl", "list", "sources" }, function(r)
    local devices = r.exitCode == 0 and parsePactlDevices(r.stdout, "Source") or {}
    audioSources = {}
    for _, device in ipairs(devices) do
      if not device.name:match("%.monitor$") then
        table.insert(audioSources, device)
      end
    end
  end)
  run({ "pactl", "get-default-sink" }, function(r)
    if r.exitCode == 0 then defaultSink = r.stdout:gsub("%s+$", "") end
  end)
  run({ "pactl", "get-default-source" }, function(r)
    if r.exitCode == 0 then defaultSource = r.stdout:gsub("%s+$", "") end
  end)
end

function refreshAll()
  refreshAudioDevices()
  hasPlayerctl = noctalia.commandExists("playerctl")

  run({ "nmcli", "-t", "-f", "WIFI", "radio" }, function(r)
    wifiOn = r.exitCode == 0 and r.stdout:lower():find("enabled", 1, true) ~= nil
    wifiStatus = wifiOn and "Enabled" or "Off"
  end)

  run({ "nmcli", "-t", "-f", "IN-USE,SSID", "device", "wifi", "list" }, function(r)
    if r.exitCode == 0 then
      for line in r.stdout:gmatch("[^\n]+") do
        local fields = splitNmcliRow(line)
        local active = fields[2]
        if fields[1] == "*" and active and active ~= "" then
          wifiStatus = active
          ssid = active
          selectedWifiSSID = active
          break
        end
      end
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
      outputMuted = r.stdout:find("MUTED", 1, true) ~= nil
      outputStatus = outputMuted and "Output muted" or "Output ready"
    end
  end)

  run({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@" }, function(r)
    if r.exitCode == 0 then
      local n = tonumber(r.stdout:match("([%d%.]+)"))
      if n then micVolume = math.floor(math.min(1, n) * 100 + 0.5) end
      micMuted = r.stdout:find("MUTED", 1, true) ~= nil
      micStatus = micMuted and "Microphone muted" or "Microphone ready"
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

function onOpen()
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

splitNmcliRow = function(line)
  local fields = {}
  local current = ""
  local index = 1
  while index <= #line do
    local char = line:sub(index, index)
    if char == "\\" and index < #line then
      local nextChar = line:sub(index + 1, index + 1)
      if nextChar == ":" or nextChar == "\\" then
        current = current .. nextChar
        index = index + 1
      else
        current = current .. char
      end
    elseif char == ":" and #fields < 3 then
      table.insert(fields, current)
      current = ""
    else
      current = current .. char
    end
    index = index + 1
  end
  table.insert(fields, current)
  return fields
end

function parseWifiNetworks(output)
  wifiNetworks = {}
  for line in output:gmatch("[^\n]+") do
    local fields = splitNmcliRow(line)
    local active = fields[1]
    local networkSsid = fields[2]
    local security = fields[3]
    local signal = fields[4]
    if networkSsid and networkSsid ~= "" then
      table.insert(wifiNetworks, {
        active = active == "*",
        ssid = networkSsid,
        security = security or "",
        signal = tonumber(signal) or 0,
      })
    end
  end
end

function scanWifi()
  wifiStatus = "Scanning…"
  render()
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(r)
    if r.exitCode == 0 then
      parseWifiNetworks(r.stdout)
      wifiStatus = #wifiNetworks .. " networks found"
    else
      wifiStatus = "Scan failed"
      noctalia.notifyError("Wi-Fi scan failed", r.stderr)
    end
  end)
end

function selectWifiNetwork(value)
  selectedWifiSSID = value
  ssid = value
  render()
end

function disconnectWifi()
  if ssid == "" then return end
  run({ "nmcli", "connection", "down", "id", ssid }, function(r)
    wifiStatus = r.exitCode == 0 and "Disconnected" or "Disconnect failed"
  end)
end

function forgetWifi()
  if ssid == "" then return end
  run({ "nmcli", "connection", "delete", "id", ssid }, function(r)
    if r.exitCode == 0 then
      wifiStatus = "Saved network forgotten"
    else
      wifiStatus = "Could not forget network"
      noctalia.notifyError("Wi-Fi", r.stderr)
    end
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
    if r.exitCode == 0 then
      password = ""
      passwordInputRevision = passwordInputRevision + 1
    end
  end)
end

function scanBluetooth()
  bluetoothStatus = "Scanning…"
  render()
  if not noctalia.commandExists("bluetoothctl") then
    bluetoothStatus = "bluetoothctl unavailable"
    render()
    return
  end
  noctalia.runAsync("bluetoothctl scan on; sleep 6; bluetoothctl devices; bluetoothctl scan off", function(r)
    bluetoothDeviceList = {}
    local seen = {}
    if r.exitCode == 0 then
      for line in r.stdout:gmatch("[^\n]+") do
        local address, name = line:match("^Device%s+([%x:]+)%s+(.+)$")
        if address and name and not seen[address] then
          seen[address] = true
          table.insert(bluetoothDeviceList, { address = address, name = name })
        end
      end
    end
    bluetoothStatus = #bluetoothDeviceList > 0 and (#bluetoothDeviceList .. " devices found") or "No devices discovered"
    render()
  end)
end

function selectBluetoothDevice(address)
  selectedBluetoothAddress = address
  deviceAddress = address
  render()
end

function pairBluetooth()
  if deviceAddress == "" then return end
  run({ "bluetoothctl", "pair", deviceAddress }, function(r)
    if r.exitCode == 0 then
      run({ "bluetoothctl", "trust", deviceAddress }, function()
        run({ "bluetoothctl", "connect", deviceAddress }, function(connectResult)
          bluetoothStatus = connectResult.exitCode == 0 and "Paired and connected" or "Paired"
        end)
      end)
    else
      bluetoothStatus = "Pairing failed"
      noctalia.notifyError("Bluetooth pairing failed", r.stderr)
    end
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

function forgetBluetooth()
  if deviceAddress ~= "" then
    run({ "bluetoothctl", "remove", deviceAddress }, function(r)
      bluetoothStatus = r.exitCode == 0 and "Device forgotten" or "Could not forget device"
      if r.exitCode == 0 then
        selectedBluetoothAddress = ""
        deviceAddress = ""
      end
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

function toggleOutputMute()
  run({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle" }, function()
    outputMuted = not outputMuted
    outputStatus = outputMuted and "Output muted" or "Output ready"
  end)
end

function setMicVolume(value)
  local n = tonumber(value)
  if n then
    micVolume = math.max(0, math.min(100, n))
    run({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", tostring(micVolume / 100) }, function()
      micStatus = "Microphone volume"
    end)
  end
end

function toggleMicMute()
  run({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle" }, function()
    micMuted = not micMuted
    micStatus = micMuted and "Microphone muted" or "Microphone ready"
  end)
end

function setOutputDevice(value)
  local device = audioSinks[(tonumber(value) or 0) + 1]
  if device then
    run({ "pactl", "set-default-sink", device.name }, function(r)
      if r.exitCode == 0 then defaultSink = device.name end
      refreshAll()
    end)
  end
end

function setInputDevice(value)
  local device = audioSources[(tonumber(value) or 0) + 1]
  if device then
    run({ "pactl", "set-default-source", device.name }, function(r)
      if r.exitCode == 0 then defaultSource = device.name end
      refreshAll()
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

noctalia.setUpdateInterval(1000)
render()
