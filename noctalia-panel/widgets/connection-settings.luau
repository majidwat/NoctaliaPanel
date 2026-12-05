function update()
  barWidget.setGlyph("network")
  barWidget.setText("Connections")
  barWidget.setTooltip("Open Wi-Fi and Bluetooth settings")
end

function onClick()
  noctalia.togglePanel("majidwat/noctalia-panel:connection-settings")
end
