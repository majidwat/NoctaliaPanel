local PANEL_ID = "majidwat/noctalia-panel:bluetooth"
function update()
  barWidget.setGlyph("bluetooth")
  barWidget.setText("Bluetooth")
  barWidget.setTooltip("Open the Bluetooth popup")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
