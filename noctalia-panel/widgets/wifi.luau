local PANEL_ID = "majidwat/noctalia-panel:wifi"
function update()
  barWidget.setGlyph("wifi")
  barWidget.setText("Wi-Fi")
  barWidget.setTooltip("Open the Wi-Fi popup")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
