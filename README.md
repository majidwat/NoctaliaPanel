# NoctaliaPanel

Independent, widget-anchored panels for Noctalia Shell **v5.6.0**.

The plugin provides four panels:
- **Control Center** — system status, focus, display brightness, audio, battery/power, notifications, and optional media controls.
- **Connection Settings** — a dedicated Wi-Fi and Bluetooth management panel.
- **Calendar** — a navigable monthly calendar with configurable clock display.
- **Theme Studio** — a live visual editor for colors, transparency, spacing, sizing, profiles, and Control Center section ordering.

The plugin also provides dedicated **Connections** and **Theme Studio** bar widgets. Add it from Noctalia's Add Widget picker to place a network icon on the bar. Clicking it opens the Wi-Fi and Bluetooth settings panel.

NoctaliaPanel adds native plugin preferences for 12/24-hour time, seconds visibility, calendar week start, and media-card visibility. The Control Center and calendar include a settings button that opens the plugin's native settings page.

**Recommended:** keep Noctalia's built-in bar widgets for their live status icons. If you want their clicks to open NoctaliaPanel, use [examples/builtin-widget-actions.toml](examples/builtin-widget-actions.toml). The sample now targets only panel IDs that actually exist in the manifest.

See [the plugin README](noctalia-panel/README.md) for compatibility, dependencies, limitations, and installation. The implementation targets Plugin API 56 and does not patch Noctalia's source.
