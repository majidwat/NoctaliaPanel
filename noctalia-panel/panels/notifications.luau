local status = "Notification controls"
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
    ui.label({ text = "Noctalia v5.6.0 does not expose notification history to third-party plugin scripts. This popup controls DND without opening the Control Center; notification history remains managed by Noctalia.", color = "secondary" }),
  }))
end

function update() render() end
function onOpen() render() end

function refresh()
  status = "Use the button below to toggle Do Not Disturb."
  render()
end

function toggleDnd()
  if busy then return end
  busy = true
  noctalia.runAsync({ "noctalia", "msg", "notification-dnd-toggle" }, function(result)
    busy = false
    if result.exitCode == 0 then
      status = "Do Not Disturb toggle requested."
    else
      status = result.stderr ~= "" and result.stderr or "Could not toggle Do Not Disturb. Verify the IPC action on this build."
    end
    render()
  end)
end

noctalia.setUpdateInterval(10000)
render()
