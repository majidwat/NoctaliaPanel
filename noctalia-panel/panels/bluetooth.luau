local status = "Checking Bluetooth…"
local devices = "Press Refresh to list paired devices."
local deviceAddress = ""
local busy = false

local function render()
  panel.render(ui.column({ gap = 10, padding = 16 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Bluetooth", fontSize = 22, fontWeight = "bold" }),
      ui.button({ text = "Refresh", onClick = "refresh" }),
    }),
    ui.label({ text = status, color = "secondary" }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Power on", onClick = "powerOn" }),
      ui.button({ text = "Power off", onClick = "powerOff" }),
    }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Start scan", onClick = "scanOn" }),
      ui.button({ text = "Stop scan", onClick = "scanOff" }),
    }),
    ui.separator({}),
    ui.label({ text = "Known devices", fontWeight = "bold" }),
    ui.scroll({ height = 145 }, { ui.label({ text = devices }) }),
    ui.separator({}),
    ui.label({ text = "Connect or disconnect by address" }),
    ui.input({ value = deviceAddress, placeholder = "AA:BB:CC:DD:EE:FF", onChange = "setAddress" }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Connect", variant = "primary", onClick = "connect" }),
      ui.button({ text = "Disconnect", onClick = "disconnect" }),
    }),
    ui.label({ text = "Requires BlueZ (bluetoothctl).", color = "secondary" }),
  }))
end

local function run(argv, callback)
  if not noctalia.commandExists(argv[1]) then
    status = argv[1] .. " is not installed."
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
  run({ "bluetoothctl", "show" }, function(result)
    status = result.exitCode == 0 and result.stdout:gsub("%s+$", "") or (result.stderr ~= "" and result.stderr or "Bluetooth unavailable.")
  end)
end

function onOpen()
  update()
end

function refresh()
  run({ "bluetoothctl", "devices" }, function(result)
    devices = result.exitCode == 0 and result.stdout:gsub("%s+$", "") or (result.stderr ~= "" and result.stderr or "Could not list devices.")
    if devices == "" then devices = "No known devices." end
  end)
end

function powerOn() run({ "bluetoothctl", "power", "on" }, function(r) status = r.stdout .. r.stderr end) end
function powerOff() run({ "bluetoothctl", "power", "off" }, function(r) status = r.stdout .. r.stderr end) end
function scanOn() run({ "bluetoothctl", "scan", "on" }, function(r) status = r.stdout .. r.stderr end) end
function scanOff() run({ "bluetoothctl", "scan", "off" }, function(r) status = r.stdout .. r.stderr end) end
function setAddress(value) deviceAddress = value end

function connect()
  if deviceAddress == "" then status = "Enter a Bluetooth address."; render(); return end
  run({ "bluetoothctl", "connect", deviceAddress }, function(r)
    status = r.exitCode == 0 and r.stdout or (r.stderr ~= "" and r.stderr or "Connection failed.")
  end)
end

function disconnect()
  if deviceAddress == "" then status = "Enter a Bluetooth address."; render(); return end
  run({ "bluetoothctl", "disconnect", deviceAddress }, function(r)
    status = r.exitCode == 0 and r.stdout or (r.stderr ~= "" and r.stderr or "Disconnect failed.")
  end)
end

noctalia.setUpdateInterval(10000)
render()
