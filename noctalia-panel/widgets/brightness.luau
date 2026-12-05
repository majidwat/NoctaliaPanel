local PANEL_ID = "majidwat/noctalia-panel:brightness"
function update()
  barWidget.setGlyph("sun")
  barWidget.setText("Brightness")
  barWidget.setTooltip("Open brightness controls")
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
