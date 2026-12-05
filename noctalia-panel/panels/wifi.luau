local wifiState = "Checking Wi-Fi…"
local networks = "Press Refresh to scan for networks."
local selectedSSID = ""
local password = ""
local busy = false

local function render()
  panel.render(ui.column({ gap = 10, padding = 16 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Wi-Fi", fontSize = 22, fontWeight = "bold" }),
      ui.button({ text = "Refresh", onClick = "refresh" }),
    }),
    ui.label({ text = wifiState, color = "secondary" }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Turn on", onClick = "wifiOn" }),
      ui.button({ text = "Turn off", onClick = "wifiOff" }),
    }),
    ui.separator({}),
    ui.label({ text = "Available networks", fontWeight = "bold" }),
    ui.scroll({ height = 150 }, { ui.label({ text = networks }) }),
    ui.separator({}),
    ui.label({ text = "Connect to a network", fontWeight = "bold" }),
    ui.input({ value = selectedSSID, placeholder = "Network name (SSID)", onChange = "setSSID" }),
    ui.input({ value = password, placeholder = "Password", password = true, onChange = "setPassword" }),
    ui.button({ text = "Connect", variant = "primary", onClick = "connect" }),
    ui.label({ text = "Requires NetworkManager (nmcli).", color = "secondary" }),
  }))
end

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    wifiState = argv[1] .. " is not installed."
    render()
    return
  end
  busy = true
  noctalia.runAsync(argv, function(result)
    busy = false
    callback(result)
    render()
  end)
end

function update()
  if busy then return end
  run({ "nmcli", "-t", "-f", "WIFI,STATE", "general" }, function(result)
    if result.exitCode == 0 then
      wifiState = result.stdout:gsub("%s+$", ""):gsub(":", " · ")
    else
      wifiState = result.stderr ~= "" and result.stderr or "Could not read Wi-Fi status."
    end
  end)
end

function onOpen()
  update()
end

function refresh()
  if busy then return end
  run({ "nmcli", "-t", "-f", "IN-USE,SSID,SECURITY,SIGNAL", "device", "wifi", "list", "--rescan", "yes" }, function(result)
    if result.exitCode == 0 then
      networks = result.stdout:gsub("%s+$", "")
      if networks == "" then networks = "No networks found." end
    else
      networks = result.stderr ~= "" and result.stderr or "Wi-Fi scan failed."
    end
  end)
end

function wifiOn()
  run({ "nmcli", "radio", "wifi", "on" }, function(result)
    if result.exitCode ~= 0 then wifiState = result.stderr end
    update()
  end)
end

function wifiOff()
  run({ "nmcli", "radio", "wifi", "off" }, function(result)
    if result.exitCode ~= 0 then wifiState = result.stderr end
    update()
  end)
end

function setSSID(value)
  selectedSSID = value
end

function setPassword(value)
  password = value
end

function connect()
  if selectedSSID == "" then
    wifiState = "Enter a network name first."
    render()
    return
  end
  local argv = { "nmcli", "device", "wifi", "connect", selectedSSID }
  if password ~= "" then
    table.insert(argv, "password")
    table.insert(argv, password)
  end
  run(argv, function(result)
    if result.exitCode == 0 then
      wifiState = "Connected: " .. selectedSSID
      password = ""
    else
      wifiState = result.stderr ~= "" and result.stderr or "Connection failed."
    end
  end)
end

noctalia.setUpdateInterval(10000)
render()
