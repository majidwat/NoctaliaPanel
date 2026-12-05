# NoctaliaPanel

Independent, widget-anchored popups for Noctalia Shell v5.6.0.

## Included popups

| Bar widget | Popup features | System integration |
|---|---|---|
| Network | Wi-Fi radio, scan nearby networks, select SSID, connect, disconnect, forget saved profile | NetworkManager / nmcli |
| Bluetooth | Adapter power, discovery, select device, pair, trust, connect, disconnect, forget | BlueZ / bluetoothctl |
| Volume | Select output and input devices, independent output/microphone volume and mute | PipeWire / WirePlumber / pactl / wpctl |
| Battery | Charge, state, time remaining, power profile | UPower / power-profiles-daemon |
| Brightness | Current level and adjustment | brightnessctl |
| Clock | Live clock, 12/24-hour format, seconds, date format, week start, timezone, navigable month view | Noctalia time API |
| Notifications | DND status, toggle, clear active, clear history | Noctalia IPC |

Clock preferences are stored in the plugin's own persistent data directory. They survive panel closure, shell restarts, and plugin updates. Noctalia configuration and source files are not modified.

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

All plugin panels declare floating placement and open-near-click defaults in plugin.toml.

## System dependencies

Install only the integrations you plan to use:

~~~sh
sudo pacman -S networkmanager bluez bluez-utils wireplumber pipewire-pulse upower brightnessctl power-profiles-daemon
~~~

Check current services before enabling anything:

~~~sh
systemctl is-active NetworkManager
systemctl is-active bluetooth
systemctl --user is-active wireplumber
~~~

Do not replace a working audio stack or blindly enable services.

## Behavior and limitations

- Wi-Fi scanning and connection require NetworkManager and a working NetworkManager service. SSIDs and passwords are passed as argv values, not interpolated into shell commands.
- Bluetooth discovery and pairing require BlueZ, a powered adapter, and permission to use the adapter. Some devices require user confirmation or a PIN/passkey in the system Bluetooth agent.
- Audio controls use PipeWire's PulseAudio compatibility interface for device enumeration/selection and WirePlumber's `wpctl` for volume and mute.
- Brightness control requires a supported backlight device and permissions for brightnessctl.
- The clock timezone selector offers system local time, Europe/Paris, UTC, and Asia/Tehran. Calendar event synchronization is not part of this popup.
- Notification history is not exposed as a list through the Noctalia v5.6.0 Plugin API. The popup can toggle DND and clear notifications, but cannot render the notification history list itself.

## Development

~~~text
noctalia-panel/
  lib/
    preferences.luau
  plugin.toml
  widgets/
  panels/
  translations/
~~~

Luau scripts hot-reload after edits. Manifest changes require a plugin refresh.
