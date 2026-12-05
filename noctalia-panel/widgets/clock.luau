function update()
  barWidget.setGlyph("calendar-clock")
  barWidget.setText(os.date("%H:%M"))
  barWidget.setTooltip(os.date("%A, %d %B %Y"))
end

function onClick()
  noctalia.togglePanel("majidwat/noctalia-panel:calendar")
end
