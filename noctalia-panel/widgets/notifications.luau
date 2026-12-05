local PANEL_ID = "majidwat/noctalia-panel:notifications"
function update()
  barWidget.setGlyph("bell")
  barWidget.setText("Notifications")
  barWidget.setTooltip("Open notification controls")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
