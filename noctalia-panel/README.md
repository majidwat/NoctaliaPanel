# NoctaliaPanel

Independent, widget-anchored popups for Noctalia Shell v5.6.0.

## Included popups

| Widget | Popup | System integration |
|---|---|---|
| Wi-Fi | Radio state, nearby networks, connect by SSID/password | NetworkManager / nmcli |
| Bluetooth | Power, discovery, connect/disconnect by MAC address | BlueZ / bluetoothctl |
| Audio | Output and microphone volume/mute | PipeWire / WirePlumber / wpctl |
| Battery | Charge, state, time remaining, power profile | UPower / power-profiles-daemon |
| Brightness | Current level and adjustment | brightnessctl |
| Clock | Live clock and calendar | Luau date/time |
| Notifications | Dedicated notification controls and DND toggle | Noctalia IPC |

Each widget opens its matching plugin panel, not the built-in Control Center.

## Compatibility

- Noctalia Shell v5.6.0
- Plugin API 56
- Wayland session
- External commands listed above must be installed for their corresponding controls.

The plugin uses only APIs available by plugin API 56. It does not patch Noctalia files.

## Install from this repository

~~~sh
noctalia msg plugins source add noctaliapanel git https://github.com/majidwat/NoctaliaPanel
noctalia msg plugins enable majidwat/noctalia-panel
noctalia msg plugins list
~~~

Then open Noctalia Settings → Bar and add the seven NoctaliaPanel widgets to the desired bar.

For every plugin panel, open Settings → Plugins → NoctaliaPanel and configure:
- Placement: Floating
- Position: Auto
- Open near clicked widget: Enabled
- Layer: Follow (already declared in the manifest)

This setting anchors each popup to the bar widget that opened it. No compositor-specific rules or coordinate polling are used.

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
- Audio controls use the default PipeWire sink/source. Device selection is not included in this implementation.
- Brightness control requires a supported backlight device and permissions for brightnessctl.
- Notification history is not exposed through the Noctalia v5.6.0 Plugin API. The dedicated notification popup provides a DND control and explains this limitation; it does not fabricate a notification list or replace Noctalia notification storage.
- The clock popup displays the current date and time. It does not claim calendar-provider/event sync.
