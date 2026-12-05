local status = "Reading notification status…"
local busy = false

local function render()
  panel.render(ui.column({ gap = 12, padding = 16 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "Notifications", fontSize = 22, fontWeight = "bold" }),
      ui.button({ text = "Refresh", onClick = "refresh" }),
    }),
    ui.label({ text = status }),
    ui.separator({}),
    ui.label({ text = "Do Not Disturb", fontWeight = "bold" }),
    ui.button({ text = "Toggle Do Not Disturb", variant = "primary", onClick = "toggleDnd" }),
    ui.row({ gap = 8 }, {
      ui.button({ text = "Clear active", onClick = "clearActive" }),
      ui.button({ text = "Clear history", onClick = "clearHistory" }),
    }),
    ui.label({ text = "Noctalia v5.6.0 exposes DND status and clear actions over IPC, but does not expose the notification history list to third-party plugin scripts. This popup controls notification state without opening the Control Center.", color = "secondary" }),
  }))
end

function update() refresh() end
function onOpen() refresh() end

function refresh()
  if busy then return end
  busy = true
  noctalia.runAsync({ "noctalia", "msg", "notification-dnd-status" }, function(result)
    busy = false
    status = result.exitCode == 0 and result.stdout:gsub("%s+$", "") or (result.stderr ~= "" and result.stderr or "Could not read DND status.")
    render()
  end)
end

local function runAction(action, successText)
  if busy then return end
  busy = true
  noctalia.runAsync({ "noctalia", "msg", action }, function(result)
    busy = false
    status = result.exitCode == 0 and successText or (result.stderr ~= "" and result.stderr or "Notification action failed.")
    render()
  end)
end

function toggleDnd()
  runAction("notification-dnd-toggle", "Do Not Disturb toggled.")
end

function clearActive()
  runAction("notification-clear-active", "Active notifications cleared.")
end

function clearHistory()
  runAction("notification-clear-history", "Notification history cleared.")
end

noctalia.setUpdateInterval(10000)
render()
