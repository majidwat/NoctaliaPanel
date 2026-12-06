function render()
  barWidget.render({
    ui.row({ gap = 5, align = "center" }, {
      ui.glyph({ name = "palette", size = 16 }),
      ui.label({ text = "Theme", fontSize = 11 }),
    })
  })
end

function onClick()
  noctalia.togglePanel("majidwat/noctalia-panel:theme-studio")
end

render()
