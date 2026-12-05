local PANEL_ID = "majidwat/noctalia-panel:battery"
function update()
  barWidget.setGlyph("battery")
  barWidget.setText("Battery")
  barWidget.setTooltip("Open battery and power controls")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
