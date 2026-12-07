# NoctaliaPanel

A standalone plugin for Noctalia Shell **v5.6.0**. All UI and behavior live in this repository; no Noctalia core files are modified.

## Panels

| Panel | Features |
|---|---|
| **Control Center** | Compact Wi-Fi and Bluetooth quick toggles, focus / Do Not Disturb, battery status, power profile, combined horizontal brightness and volume sliders, notifications, and optional media controls |
| **Connection Settings** | Dedicated Wi-Fi network scanning, network selection, password-based connection, active-profile disconnect, Bluetooth discovery, pairing/trusting, connect, and disconnect |
| **Calendar** | Monthly calendar navigation, configurable first weekday, and configurable clock display |

The panels are independent plugin-owned surfaces. Theme Studio is a fourth panel dedicated to visual customization. The Connections bar widget opens the dedicated Connection Settings panel; the other system widgets open the Control Center, and the clock opens the calendar.

## Visual Theme Studio

Add the **Theme Studio** widget from Noctalia’s Add Widget picker, or open its panel with:

~~~sh
noctalia msg panel-toggle majidwat/noctalia-panel:theme-studio
~~~

The visual editor provides:
- Live color editing for panel surfaces, cards, text, secondary text, accent, and borders.
- Alpha transparency controls through the native color picker.
- Sliders for panel/card corner radius, padding, spacing, body and heading sizes, and icon scale.
- Drag-and-drop ordering of Control Center sections, with arrow controls as an alternative.
- Named theme profiles, persistent storage across plugin updates, and reset/apply actions.

The editor previews changes immediately and persists them in the plugin data directory. Theme state is shared with the plugin’s panels; Control Center section order is configurable. Panel surface dimensions remain host-owned by Noctalia’s panel manifest and cannot be resized live by a plugin.

## Native plugin settings

Open **Noctalia Settings → Plugins → NoctaliaPanel** and select its gear button. The Control Center and calendar also have a Settings button that opens this page directly.

Available preferences:
- **Clock format:** 12-hour or 24-hour
- **Show seconds:** show seconds in the bar clock and calendar
- **First day of week:** Monday or Sunday
- **Show media controls:** show or hide the media card in the Control Center

These settings use Noctalia's native plugin settings schema and persistence. No separate preferences file is created or edited by this plugin.

## Add the Connections icon

1. Open Noctalia's bar **Add Widget** picker.
2. Find the **NoctaliaPanel** plugin widgets.
3. Add **connection-settings** to the bar.
4. Click its network icon to open Wi-Fi and Bluetooth settings.

The new icon is optional and does not replace the built-in network or Bluetooth status widgets.

## Compatibility

- Noctalia Shell v5.6.0
- Plugin API 56
- Wayland session

The plugin uses APIs available in Plugin API 56 and does not patch Noctalia source files.

## Install from this repository

~~~sh
noctalia msg plugins source add noctaliapanel git https://github.com/majidwat/NoctaliaPanel
noctalia msg plugins enable majidwat/noctalia-panel
noctalia msg plugins list
~~~

If the source already exists, update it instead of adding it again:

~~~sh
noctalia msg plugins update noctaliapanel
~~~

## System dependencies

Install only the integrations you plan to use:

~~~sh
sudo pacman -S networkmanager bluez bluez-utils wireplumber upower brightnessctl power-profiles-daemon
~~~

playerctl is optional and only needed for media controls.

Check current services before enabling anything:

~~~sh
systemctl is-active NetworkManager
systemctl is-active bluetooth
systemctl --user is-active wireplumber
~~~

Do not replace a working audio stack or blindly enable services.

## Implementation notes and limitations

- Wi-Fi scanning and connection require NetworkManager and a working NetworkManager service. SSIDs and passwords are passed as argv values, not interpolated into shell commands.
- Wi-Fi disconnect targets the active NetworkManager wireless connection profile, not a guessed interface name.
- Bluetooth discovery and connection require BlueZ and a powered adapter. Discovery runs for a short interval before the device list is refreshed.
- Audio controls use the default PipeWire sink. This panel does not enumerate or switch audio devices.
- Brightness control requires a supported backlight device and permissions for brightnessctl.
- Notification history is not exposed as a list through the Noctalia v5.6.0 Plugin API. The Control Center can toggle DND and clear notifications, but does not render notification history.
- The calendar is a navigable local monthly calendar. It does not claim calendar-provider/event synchronization.

## Development layout

~~~text
noctalia-panel/
  plugin.toml
  translations/
  widgets/
  panels/
~~~
