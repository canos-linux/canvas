# Canvas

The desktop of **[CanOS](https://canos-linux.github.io/)** – a shell for Hyprland, built with [Quickshell](https://quickshell.org).

**Yes, I CanOS.**

## Features

- **Living Island** – clock, music, volume, brightness, battery, workspaces and notifications in one island that grows when something happens
- **Control Center** – Wi-Fi, Bluetooth, audio devices and app volume, night light, power profiles, system rings
- **Notifications** – stacked by app, actions, inline replies, images, remind later, mute per app, do not disturb
- **Looks** – light and dark mode, window styles, five animation styles, island as pill, notch or bar, four lock screen clocks
- **Dock** – pinned and open apps at the bottom, left or right, optional
- **Overview** – windows zoom in, drag them between workspaces, search and close (Super + Tab)
- **Screenshot tools** – editor with arrow, pen, text, pixelate and crop, copy text from the screen, color picker
- **Widgets** – clock, weather, system, calendar, music, notes, to-do, photo, batteries, countdown
- **Settings** with search – look, island, displays (resolution, refresh rate, scale, arrange), touchpad, mouse, keyboard layouts, default apps, account, date & time, updates, system info
- App launcher that also finds actions and settings, theme switcher (Super + T), power menu, area screenshots, clipboard history
- Keyboard shortcuts: overview with Super + F1, change them or add your own commands in Settings
- Power saving: display off, automatic sleep on battery, laptop lid
- Update notice once a day, nothing is installed on its own
- Store with progress and cancel; the computer does not turn off in the middle of an installation
- Lock screen with idle lock and lock on sleep, own polkit password dialog, battery warnings, charging animation
- Live wallpaper, glass look, colors generated from the theme
- Welcome app on first start
- English and German (`core/Lang.qml`)

## Run

```
bin/canvas start
```

Needs Hyprland ≥ 0.57 (Lua config), Quickshell, NetworkManager, BlueZ, PipeWire, UPower, power-profiles-daemon, hyprsunset, ImageMagick and Tesseract. On CanOS everything is preinstalled.

## Commands

`canvas start|stop|restart|log` · `canvas launcher|themes|center|settings [page]|power|clipboard|screenshot|lock|welcome` · `canvas wifi|bluetooth|audio|micmute|nightlight|profile` · `canvas theme <name>` · `canvas notify <app> <title> <text>`

| Keys | Command |
| --- | --- |
| Super + D | `canvas launcher` |
| Super + T | `canvas themes` |
| Super + B | `canvas center` |
| Super + I | `canvas settings` |
| Super + V | `canvas clipboard` |
| Super + L | `canvas lock` |
| Super + F1 | `canvas shortcuts` |
| Super + Tab | `canvas overview` |
| Print | `canvas screenshot` |
| Super + Shift + T | `canvas text` (copy text from the screen) |
| Super + Shift + C | `canvas color` (color picker) |

## License

GPL-3.0 – see [LICENSE](LICENSE). Made by the creator of CanOS.
