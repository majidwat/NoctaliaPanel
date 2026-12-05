local PANEL_ID = "majidwat/noctalia-panel:clock"
function update()
  barWidget.setGlyph("calendar-clock")
  barWidget.setText(os.date("%H:%M"))
  barWidget.setTooltip(os.date("%A, %d %B %Y"))
end
function onClick()
  noctalia.togglePanel(PANEL_ID)
end
