local function render()
  panel.render(ui.column({ gap = 12, padding = 18, align = "center" }, {
    ui.label({ text = os.date("%H:%M:%S"), fontSize = 42, fontWeight = "bold" }),
    ui.label({ text = os.date("%A, %d %B %Y"), fontSize = 16 }),
    ui.separator({}),
    ui.label({ text = os.date("%B %Y"), fontSize = 20, fontWeight = "bold" }),
    ui.label({ text = os.date("%A") .. " · " .. os.date("%d"), color = "secondary" }),
  }))
end

function update() render() end
function onOpen() render() end

noctalia.setUpdateInterval(1000)
render()
