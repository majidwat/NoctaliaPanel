local wifiOn = false
local bluetoothOn = false
local wifiStatus = "Checking…"
local bluetoothStatus = "Checking…"
local wifiNetworks = {}
local bluetoothDevices = {}
local selectedSSID = ""
local activeConnection = ""
local selectedAddress = ""
local password = ""
local passwordRevision = 0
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
    if callback then
      callback(result)
    end
    render()
  end)
end

local function splitNmcliRow(line)
  local fields = {}
  local current = ""
  local escaped = false

  for index = 1, #line do
    local char = line:sub(index, index)
    if escaped then
      current = current .. char
      escaped = false
    elseif char == "\\" then
      escaped = true
    elseif char == ":" then
      table.insert(fields, current)
      current = ""
    else
      current = current .. char
    end
  end

  if escaped then
    current = current .. "\\"
  end
  table.insert(fields, current)
  return fields
end

local function parseWifi(output)
  wifiNetworks = {}
  for line in output:gmatch("[^\n]+") do
    local fields = splitNmcliRow(line)
    local ssid = fields[2]
    if ssid and ssid ~= "" then
      table.insert(wifiNetworks, {
        active = fields[1] == "*",
        ssid = ssid,
        security = fields[3] or "",
        signal = tonumber(fields[4]) or 0,
      })
    end
  end
end

local function parseBluetooth(output)
  bluetoothDevices = {}
  local seen = {}
  for line in output:gmatch("[^\n]+") do
    local address, name = line:match("^Device%s+([%x:]+)%s+(.+)$")
    if address and name and not seen[address] then
      seen[address] = true
      table.insert(bluetoothDevices, { address = address, name = name })
    end
  end
end

local function sectionTitle(title, glyph, status)
  return ui.row({ align = "center", gap = 9 }, {
    ui.column({ width = 34, height = 34, radius = 17, fill = theme.card or "surface_container_high", align = "center", justify = "center" }, {
      themedGlyph({ name = glyph, size = theme.iconSize or 17, color = theme.text or "on_surface" }),
    }),
    ui.column({ gap = 2, flexGrow = 1 }, {
      themedLabel({ text = title, fontSize = (theme.fontSize or 12) + 1, fontWeight = "bold" }),
      themedLabel({ text = status, fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary", maxLines = 1 }),
    }),
  })
end

local function connectionCard(children)
  return ui.column({
    gap = theme.gap or 10,
    padding = theme.padding or 14,
    fill = theme.card or "surface_container/0.84",
    border = theme.border or "outline_variant/0.30",
    borderWidth = 1,
    radius = theme.cardRadius or 18,
  }, children)
end

function render()
  local wifiChildren = {
    sectionTitle("Wi-Fi", "wifi", wifiStatus),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = "Wireless networking", fontSize = math.max(9, (theme.fontSize or 12) - 1), color = theme.muted or "secondary" }),
      ui.toggle({ checked = wifiOn, onChange = "setWifi" }),
    }),
    ui.row({ gap = 7 }, {
      ui.button({ text = "Scan networks", glyph = "radar", variant = "secondary", controlSize = "sm", onClick = "scanWifi" }),
      ui.button({ text = "Disconnect", glyph = "unlink", variant = "ghost", controlSize = "sm", onClick = "disconnectWifi" }),
    }),
  }

  if #wifiNetworks > 0 then
    table.insert(wifiChildren, themedLabel({ text = "Available networks", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }))
    for index, network in ipairs(wifiNetworks) do
      if index > 10 then
        break
      end
      local label = network.ssid
      if network.security ~= "" then
        label = label .. " · " .. network.security
      end
      label = label .. " · " .. tostring(network.signal) .. "%"
      table.insert(wifiChildren, ui.button({
        text = label,
        glyph = network.active and "check" or "wifi",
        variant = selectedSSID == network.ssid and "primary" or "ghost",
        controlSize = "sm",
        width = 320,
        contentAlign = "start",
        onClick = function()
          selectedSSID = network.ssid
          render()
        end,
      }))
    end
  end

  table.insert(wifiChildren, ui.input({
    key = "selected-ssid-" .. selectedSSID,
    value = selectedSSID,
    placeholder = "Network name",
    controlSize = "sm",
    onChange = "setSSID",
  }))
  table.insert(wifiChildren, ui.input({
    key = "wifi-password-" .. tostring(passwordRevision),
    value = password,
    placeholder = "Password (leave empty for open networks)",
    password = true,
    controlSize = "sm",
    onChange = "setPassword",
  }))
  table.insert(wifiChildren, ui.button({
    text = "Connect to selected network",
    glyph = "wifi",
    variant = "primary",
    controlSize = "sm",
    onClick = "connectWifi",
  }))

  local bluetoothChildren = {
    sectionTitle("Bluetooth", "bluetooth", bluetoothStatus),
    ui.row({ align = "center", justify = "space_between" }, {
      themedLabel({ text = "Bluetooth radio", fontSize = math.max(9, (theme.fontSize or 12) - 1), color = theme.muted or "secondary" }),
      ui.toggle({ checked = bluetoothOn, onChange = "setBluetooth" }),
    }),
    ui.button({
      text = "Scan for devices",
      glyph = "bluetooth-searching",
      variant = "secondary",
      controlSize = "sm",
      onClick = "scanBluetooth",
    }),
  }

  if #bluetoothDevices > 0 then
    table.insert(bluetoothChildren, themedLabel({ text = "Discovered devices", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }))
    for index, device in ipairs(bluetoothDevices) do
      if index > 10 then
        break
      end
      table.insert(bluetoothChildren, ui.button({
        text = device.name .. " · " .. device.address,
        glyph = "bluetooth",
        variant = selectedAddress == device.address and "primary" or "ghost",
        controlSize = "sm",
        width = 320,
        contentAlign = "start",
        onClick = function()
          selectedAddress = device.address
          render()
        end,
      }))
    end
  end

  table.insert(bluetoothChildren, ui.input({
    key = "selected-bluetooth-" .. selectedAddress,
    value = selectedAddress,
    placeholder = "Device address",
    controlSize = "sm",
    onChange = "setBluetoothAddress",
  }))
  table.insert(bluetoothChildren, ui.row({ gap = 7 }, {
    ui.button({ text = "Pair", glyph = "link", controlSize = "sm", onClick = "pairBluetooth" }),
    ui.button({ text = "Connect", glyph = "bluetooth", variant = "primary", controlSize = "sm", onClick = "connectBluetooth" }),
    ui.button({ text = "Disconnect", variant = "ghost", controlSize = "sm", onClick = "disconnectBluetooth" }),
  }))

  theme = noctalia.state.get("theme") or theme
  panel.render(ui.column({ gap = theme.gap or 12, padding = theme.padding or 14, fill = theme.panel or "transparent", radius = theme.panelRadius or 0, flexGrow = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2 }, {
        themedLabel({ text = "Connection Settings", fontSize = theme.titleSize or 17, fontWeight = "bold", color = theme.text or "on_surface" }),
        themedLabel({ text = "Manage wireless networks and Bluetooth devices", fontSize = math.max(8, (theme.fontSize or 12) - 2), color = theme.muted or "secondary" }),
      }),
      ui.row({ gap = 2, align = "center" }, {
        ui.button({ glyph = "settings", variant = "ghost", tooltip = "Plugin settings", onClick = "openPluginSettings" }),
        ui.button({ glyph = "x", variant = "ghost", tooltip = "Close preview", onClick = "closePreview" }),
      }),
    }),
    ui.scroll({ gap = theme.gap or 10, flexGrow = 1 }, {
      connectionCard(wifiChildren),
      connectionCard(bluetoothChildren),
    }),
  }))
end

function refreshStatus()
  run({ "nmcli", "-t", "-f", "WIFI", "radio" }, function(result)
    wifiOn = result.exitCode == 0 and result.stdout:lower():find("enabled", 1, true) ~= nil
    wifiStatus = wifiOn and "Enabled" or "Off"
  end)

  run({ "nmcli", "-t", "-f", "IN-USE,SSID", "device", "wifi", "list" }, function(result)
    if result.exitCode == 0 then
      for line in result.stdout:gmatch("[^\n]+") do
        local fields = splitNmcliRow(line)
        if fields[1] == "*" and fields[2] and fields[2] ~= "" then
          selectedSSID = fields[2]
          wifiStatus = fields[2]
          break
        end
      end
    end
  end)

  run({ "nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active" }, function(result)
    activeConnection = ""
    if result.exitCode == 0 then
      for line in result.stdout:gmatch("[^\n]+") do
        local fields = splitNmcliRow(line)
        if fields[2] == "802-11-wireless" then
          activeConnection = fields[1] or ""
          break
        end
      end
    end
  end)

  run({ "bluetoothctl", "show" }, function(result)
    bluetoothOn = result.exitCode == 0 and result.stdout:find("Powered: yes", 1, true) ~= nil
    bluetoothStatus = bluetoothOn and "Powered on" or "Off"
  end)
end

function onOpen()
  loadSavedTheme()
  refreshStatus()
end

function update()
  render()
end

function setWifi(value)
  local enabled = value == true or value == "true"
  run({ "nmcli", "radio", "wifi", enabled and "on" or "off" }, function(result)
    wifiOn = result.exitCode == 0 and enabled
    wifiStatus = result.exitCode == 0 and (enabled and "Enabled" or "Off") or "Could not change Wi-Fi state"
  end)
end

function setBluetooth(value)
  local enabled = value == true or value == "true"
  run({ "bluetoothctl", "power", enabled and "on" or "off" }, function(result)
    bluetoothOn = result.exitCode == 0 and enabled
    bluetoothStatus = result.exitCode == 0 and (enabled and "Powered on" or "Off") or "Could not change Bluetooth state"
  end)
end

function scanWifi()
  wifiStatus = "Scanning…"
  render()
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(result)
    if result.exitCode == 0 then
      parseWifi(result.stdout)
      wifiStatus = tostring(#wifiNetworks) .. " networks found"
    else
      wifiStatus = "Scan failed"
      noctalia.notifyError("Wi-Fi scan failed", result.stderr)
    end
  end)
end

function setSSID(value)
  selectedSSID = value
end

function setPassword(value)
  password = value
end

function connectWifi()
  if selectedSSID == "" then
    noctalia.notifyError("Wi-Fi", "Select or enter a network name first.")
    return
  end

  local args = { "nmcli", "device", "wifi", "connect", selectedSSID }
  if password ~= "" then
    table.insert(args, "password")
    table.insert(args, password)
  end

  wifiStatus = "Connecting…"
  run(args, function(result)
    if result.exitCode == 0 then
      wifiStatus = "Connected to " .. selectedSSID
      password = ""
      passwordRevision = passwordRevision + 1
      refreshStatus()
    else
      wifiStatus = "Connection failed"
      noctalia.notifyError("Wi-Fi connection failed", result.stderr)
    end
  end)
end

function disconnectWifi()
  if activeConnection == "" then
    noctalia.notifyError("Wi-Fi", "No active Wi-Fi connection was found.")
    return
  end
  run({ "nmcli", "connection", "down", "id", activeConnection }, function(result)
    wifiStatus = result.exitCode == 0 and "Disconnected" or "Disconnect failed"
    if result.exitCode == 0 then
      activeConnection = ""
      refreshStatus()
    else
      noctalia.notifyError("Wi-Fi disconnect failed", result.stderr)
    end
  end)
end

function scanBluetooth()
  bluetoothStatus = "Scanning for devices…"
  render()
  run({ "bluetoothctl", "scan", "on" }, function(startResult)
    if startResult.exitCode ~= 0 then
      bluetoothStatus = "Bluetooth scan failed"
      noctalia.notifyError("Bluetooth scan failed", startResult.stderr)
      return
    end

    run({ "sleep", "6" }, function()
      run({ "bluetoothctl", "devices" }, function(result)
        if result.exitCode == 0 then
          parseBluetooth(result.stdout)
        end
        run({ "bluetoothctl", "scan", "off" }, function()
          bluetoothStatus = #bluetoothDevices > 0 and (tostring(#bluetoothDevices) .. " devices found") or "No devices discovered"
        end)
      end)
    end)
  end)
end

function setBluetoothAddress(value)
  selectedAddress = value
end

function pairBluetooth()
  if selectedAddress == "" then
    return
  end
  run({ "bluetoothctl", "pair", selectedAddress }, function(result)
    if result.exitCode == 0 then
      run({ "bluetoothctl", "trust", selectedAddress }, function(trustResult)
        if trustResult.exitCode == 0 then
          bluetoothStatus = "Device paired and trusted"
        else
          bluetoothStatus = "Paired, trust failed"
        end
      end)
    else
      bluetoothStatus = "Pairing failed"
      noctalia.notifyError("Bluetooth pairing failed", result.stderr)
    end
  end)
end

function connectBluetooth()
  if selectedAddress == "" then
    return
  end
  run({ "bluetoothctl", "connect", selectedAddress }, function(result)
    bluetoothStatus = result.exitCode == 0 and "Connected" or "Connection failed"
    if result.exitCode ~= 0 then
      noctalia.notifyError("Bluetooth connection failed", result.stderr)
    end
  end)
end

function disconnectBluetooth()
  if selectedAddress == "" then
    return
  end
  run({ "bluetoothctl", "disconnect", selectedAddress }, function(result)
    bluetoothStatus = result.exitCode == 0 and "Disconnected" or "Disconnect failed"
  end)
end

function openPluginSettings()
  noctalia.openSettings()
end

function closePreview()
  panel.close()
end

noctalia.setUpdateInterval(30000)
render()
