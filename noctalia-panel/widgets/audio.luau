local PANEL_ID = "majidwat/noctalia-panel:audio"
function update()
  barWidget.setGlyph("volume-2")
  barWidget.setText("Audio")
  barWidget.setTooltip("Open audio controls")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
