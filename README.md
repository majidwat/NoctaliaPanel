# NoctaliaPanel

Independent, widget-anchored popups for Noctalia Shell **v5.6.0**.

The plugin provides seven separate panels: Wi-Fi, Bluetooth, audio, battery/power, brightness, clock/calendar, and notification controls. Each panel is configured to float and open near the widget that invoked it.

**Recommended:** keep Noctalia's built-in bar widgets (so their native status icons and labels remain intact) and use the overrides in [examples/builtin-widget-actions.toml](examples/builtin-widget-actions.toml). They redirect only the left-click action to the matching independent NoctaliaPanel popup.

See [the plugin README](noctalia-panel/README.md) for compatibility, dependencies, limitations, and installation. The implementation targets Plugin API 56 and does not patch Noctalia's source.
