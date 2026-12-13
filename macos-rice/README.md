# macos-rice

A complete macOS-style desktop for **CachyOS + Hyprland**, with the whole
shell written in **Quickshell**. It copies the layout, the glass materials
and colours, and the motion of macOS 26 (Tahoe), then plugs them into
Hyprland: tiling where you want it, ⌘ = Super, and it all runs on Wayland.

| Dark | Light |
|---|---|
| ![Control Center](docs/dark-control-center.jpg) | ![Apps](docs/light-apps.jpg) |
| ![Notification Center](docs/dark-notification-center.jpg) | ![Menu](docs/light-menu.jpg) |

*(Screenshots are from a headless test run, so there's no blur, no Wi-Fi or
Bluetooth, and no running apps. On Hyprland the panels are frosted glass.)*

## What you get

**Menu bar** (transparent, like macOS 26)
- Logo menu: About This PC, System Settings, App Store, Force Quit, Sleep,
  Restart, Shut Down, Lock Screen, Log Out
- Bold name of the frontmost app, then File / Edit / View / Go / Window / Help.
  These menus really work: they send the matching shortcuts to the app, list
  and switch windows, minimize, move to other spaces, and so on.
- Menus switch as you hover once one is open, just like on a Mac
- Status area: tray icons (in monochrome), Now Playing, Spaces dots, input
  source, VPN, Bluetooth, Wi-Fi/Ethernet, battery, Spotlight, Control Center,
  and the clock (with a moon icon while Do Not Disturb is on)
- Text turns white or black to suit the wallpaper behind it

**Control Center**: a Wi-Fi / Bluetooth / VPN / Phone (KDE Connect) block,
Focus, Dark Mode, Night Shift, Display and Sound sliders, Now Playing, a
screenshot button, the secondary display switch, the energy mode and Keep
Awake. Wi-Fi (with password entry), Bluetooth and Sound each open a detail
page.

**Notifications**: banners that slide in from the top right and stay put
while you hover, with action buttons and a close button. The Notification
Center (click the clock or ⌘N) groups them by app and stacks them, with
Calendar, Weather and System widgets underneath.

**Dock**: pinned and running apps, a separator, minimized windows and the
Trash. Icons magnify under the pointer, show a dot while running, bounce on
launch and show a name tooltip. The right-click menus have Keep in Dock,
Show All Windows, Hide and Quit, and the Dock can hide itself (⌥⌘D). It
slides away when a window goes full screen.

**Spotlight** (⌘Space): searches apps, files (`fd`), system actions and the
clipboard history (`cliphist`). Type maths for a quick result, `> cmd` to run
a command in the terminal, or fall back to a web search. The Apps view gives
you the macOS 26 grid of every app. Switch modes with ⌘1–⌘4 or Tab.

**Mission Control** (⌃⌘↑, F3, or a 3-finger swipe up): live window
thumbnails fly out into a grid. Above them sits the Spaces bar with
miniatures of each space and a + button. Drag a window onto a space to move
it there.

**⌘Tab app switcher**: hold ⌘ and press Tab or ⇧Tab to step through apps. Q
quits the selected one, H hides it, and letting go of ⌘ switches.

**And more**: the volume, brightness and input-source pop-ups (the macOS 26
style that drops down at the top right), the Shut Down / Restart / Log Out
alerts with their 60-second countdown, About This PC, Force Quit, a polkit
password dialog (the shell acts as your polkit agent), a keyboard-shortcuts
sheet, hot corners, and a wallpaper that cross-fades between its light and
dark versions.

**The rest of the desktop is themed to match**
- Hyprland: rounded corners, thin light borders, big soft shadows, frosted
  blur, spring animations (windows pop in, spaces slide), macOS key bindings,
  touchpad gestures
- hyprlock: the macOS lock screen (big clock, avatar, glass password pill),
  plus hypridle for dimming, locking, display off and suspend
- SDDM login screen in the same style
- GTK 3/4 and libadwaita with WhiteSur, Qt through qt6ct + Kvantum
  WhiteSur, WhiteSur icons and cursors, Inter as the system font (SF Pro is
  used if you have it installed)
- kitty with Apple's system colours, translucent, light and dark versions
- fastfetch styled like "About This Mac"
- One switch (⌥⌃⌘A, the Control Center tile, or `appearance.sh toggle`)
  changes light/dark everywhere: shell, GTK, Qt, kitty, Hyprland borders,
  and the wallpaper

## Install

```bash
git clone https://github.com/aguycalledt/waybar-scripts
cd waybar-scripts/macos-rice
./install.sh            # packages + configs + SDDM theme
```

Options: `--no-packages` (copy configs only), `--no-sddm`, `-y`.

The installer moves anything it replaces to `~/.config/macos-rice-backup-<date>/`
and never overwrites your own `~/.config/hypr/user.lua` or
`~/.config/macos-rice/shell.json`. Log out, pick Hyprland, done.

It needs **Hyprland 0.55 or newer** (the Lua config) and **Quickshell 0.3**.
Everything the shell uses comes from CachyOS/Arch packages, and the WhiteSur
themes come from the AUR (or from upstream if no AUR helper is installed).

## Make it yours

| What | Where |
|---|---|
| Keyboard layout, terminal, monitors, extra binds and autostart | `~/.config/hypr/user.lua` (examples inside) |
| Dock apps, Dock size and magnification, auto-hide, 24 h clock, hot corners, weather city, hidden audio outputs, VPN unit, secondary monitor | `~/.config/macos-rice/shell.json` (the shell reloads it live) |
| Light / Dark | ⌥⌃⌘A, the Control Center, or `~/.config/hypr/scripts/macos/appearance.sh light\|dark\|toggle` |
| Wallpaper | `appearance.sh wallpaper ~/Pictures/my.jpg` (`reset` brings the light/dark pair back), or the "Change Wallpaper…" action in Spotlight |
| Liquid-glass blur | set `LIQUID_GLASS = true` at the top of `hyprland.lua` (Hyprland's acrylic blur) |

You can also drive the shell from scripts:
`qs -c macos ipc call <target> <function>`, with targets such as
`spotlight open|apps|clipboard`, `missionControl toggle`,
`controlCenter toggle`, `notifications toggle|clear|dnd`,
`popup open wifi 1700`, `appearance toggle`, `wallpaper reload` and
`power shutdown|restart|logout`.

## Shortcuts

⌘ is the Super key.

| | |
|---|---|
| ⌘Space / ⌥Space | Spotlight |
| ⌘Tab, ⇧⌘Tab | Switch apps |
| ⌃⌘↑ / F3 / 3-finger up | Mission Control |
| ⌘A / ⌘N | Control Center / Notification Center |
| ⌘Q · ⌘W · ⌘M · ⌘H · ⌥⌘H | Quit · Close · Minimize · Hide · Hide others |
| ⌘F / ⌃⌘F | Fill the screen / Full screen |
| ⌘T | Float or tile the window |
| ⌘←→↑↓ · ⇧⌘←→↑↓ | Focus · swap windows |
| ⌘1…0 · ⌃⌘1…0 · ⌃⌘←→ | Go to space · move window there · previous/next space |
| ⇧⌘3 · ⇧⌘4 · ⇧⌘5 · ⇧⌘6 | Screenshot of the screen · an area · a window · an area into the editor |
| ⌥⌘⎋ | Force Quit |
| ⌃⌘Q / ⌘L | Lock the screen |
| ⌃⌥Space | Next input source |
| ⌥⌃⌘A | Dark/Light |
| ⌘Return · ⌘E | Terminal · Files |
| ⌘/ | All shortcuts |

## Layout

```
config/hypr/            hyprland.lua (Lua config), user.lua, hypridle, hyprlock, scripts/macos/*
config/quickshell/macos shell.qml + common/ services/ widgets/ modules/{menubar,controlcenter,
                        notifications,dock,spotlight,missioncontrol,switcher,osd,dialogs,desktop}
config/…                kitty, gtk-3.0/4.0, qt6ct, Kvantum, fastfetch, portals, shell.json
sddm/macos              login theme
wallpapers/             light.jpg / dark.jpg (original, made by tools/make-wallpapers.py)
```

The scripts in this repository (`auto-bluetooth.sh`, `journal-reminder.sh`,
VPN, KDE Connect, sound output, secondary screen) get installed into
`~/.config/hypr/scripts`. Two of them start automatically, and the rest
are built into the shell: the VPN tile, the Phone tile, the output picker
(which honours `hiddenSinks`), and the Display tile.

macOS is a trademark of Apple Inc. This project isn't affiliated with Apple
and doesn't include any Apple fonts, icons or artwork.
