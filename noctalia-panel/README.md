# NoctaliaPanel

Independent, widget-anchored popups and configurable controls for Noctalia Shell v5.6.0.

## Included popups

| Existing bar widget | Independent popup | System integration |
|---|---|---|
| Network | Wi-Fi radio state, nearby networks, connect by SSID/password | NetworkManager / nmcli |
| Bluetooth | Power, discovery, connect/disconnect by MAC address | BlueZ / bluetoothctl |
| Volume | Output and microphone volume/mute | PipeWire / WirePlumber / wpctl |
| Battery | Charge, state, time remaining, power profile | UPower / power-profiles-daemon |
| Brightness | Current level and adjustment | brightnessctl |
| Clock | Configurable live clock and navigable monthly calendar | Luau date/time |
| Connections | Dedicated Wi-Fi and Bluetooth settings panel | NetworkManager / BlueZ |
| Notifications | DND status, toggle, clear active, clear history | Noctalia IPC |

Each plugin panel is independent. Clicking one of these widgets does not open the built-in Control Center.

## Compatibility

- Noctalia Shell v5.6.0
- Plugin API 56
- Wayland session

The plugin uses only APIs available by plugin API 56. It does not patch Noctalia files.

## Install from this repository

~~~sh
noctalia msg plugins source add noctaliapanel git https://github.com/majidwat/NoctaliaPanel
noctalia msg plugins enable majidwat/noctalia-panel
noctalia msg plugins list
~~~

Then keep the built-in bar widgets and merge the contents of [examples/builtin-widget-actions.toml](../examples/builtin-widget-actions.toml) into your Noctalia config. This changes only their left-click actions; their native status display remains intact.

All seven plugin panels already declare these defaults in plugin.toml:
- Placement: Floating
- Position: Auto
- Open near clicked widget: Enabled
- Layer: Follow

No manual placement changes should be necessary unless you have overridden the plugin's panel settings before.

## Settings

NoctaliaPanel exposes native plugin settings in **Noctalia Settings → Plugins → NoctaliaPanel**. Open the plugin's gear button from the Control Center or calendar panel to jump directly to that page.

Available preferences:
- Clock format: 12-hour or 24-hour
- Show seconds in the bar clock and calendar
- First day of the calendar week: Monday or Sunday
- Show or hide the media card in the Control Center

Settings use the Noctalia plugin manifest schema and are stored by Noctalia. No separate settings file or manual JSON editing is required.

## Connection settings icon

Add **NoctaliaPanel → Connections** from the bar's Add Widget picker. Its network icon opens a dedicated Connection Settings panel with:
- Wi-Fi radio toggle, network scan, network selection, password entry, connect, and disconnect
- Bluetooth power toggle, active discovery, device selection, pair/trust, connect, and disconnect

The icon is a separate widget entry and does not replace the built-in network or Bluetooth status widgets. You can place it wherever you want on the bar.

## System dependencies

Install only the integrations you plan to use:

~~~sh
sudo pacman -S networkmanager bluez bluez-utils wireplumber upower brightnessctl power-profiles-daemon
~~~

Check current services before enabling anything:

~~~sh
systemctl is-active NetworkManager
systemctl is-active bluetooth
systemctl --user is-active wireplumber
~~~

Do not replace a working audio stack or blindly enable services.

## Important limitations

- Wi-Fi scanning/connection requires NetworkManager and a working NetworkManager service. SSIDs and passwords are passed as argv values, not interpolated into shell commands.
- Bluetooth discovery and connection require BlueZ and a powered adapter.
- Audio controls use the default PipeWire sink/source. Device selection is not included.
- Brightness control requires a supported backlight device and permissions for brightnessctl.
- Notification history is not exposed as a list through the Noctalia v5.6.0 Plugin API. This popup can read DND status, toggle DND, clear active notifications, and clear history, but cannot render the notification history list itself.
- The clock popup includes a navigable monthly calendar but does not claim calendar-provider/event sync.

## Development

~~~text
noctalia-panel/
  plugin.toml
  widgets/
  panels/
  translations/
~~~

Luau scripts hot-reload after edits. Manifest changes require a config reload or plugin refresh.
