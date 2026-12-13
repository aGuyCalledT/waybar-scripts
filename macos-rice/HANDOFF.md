# Handoff notes for the next agent

This folder is a macOS 26 (Tahoe) style desktop for CachyOS + Hyprland. The
shell is Quickshell, and the theming covers GTK, Qt (Kvantum), kitty, SDDM and
fastfetch. `README.md` describes it for users. This file explains how it is
built, what has been checked, and what is still missing.

## Target versions

- **Hyprland 0.57.x with a Lua config** (`config/hypr/hyprland.lua`). Since
  0.55, Hyprland ignores `.conf` files once a Lua config exists.
  - `hyprctl dispatch` takes Lua such as `hl.dsp.exit()`.
  - `hyprctl keyword` no longer exists. Use `hyprctl eval '<lua>'` instead.
  - Check a config with
    `Hyprland --verify-config --i-am-really-stupid -c <file>`.
- **Quickshell 0.3.x**. It uses:
  - `BackgroundEffect.blurRegion`, which needs the compositor's
    ext-background-effect protocol
  - `ScreencopyView`, `HyprlandFocusGrab` and `GlobalShortcut` (app id `macos`)
  - `IpcHandler`, `NotificationServer` and `PolkitAgent`
- The icon theme is WhiteSur-dark, set with `//@ pragma IconTheme` in
  `shell.qml`.
- The user's own config files, `config/hypr/user.lua` and
  `config/macos-rice/shell.json`, are never overwritten by `install.sh`.

## Layout

```
install.sh                  installer (flags: --no-packages --no-sddm -y)
config/hypr/hyprland.lua    binds, gestures, rules, animations (macOS curves)
config/hypr/user.lua        the user's overrides (loaded last)
config/hypr/scripts/macos/  appearance.sh (light/dark for everything), screenshot.sh
config/quickshell/macos/
  shell.qml                 entry point: instantiates modules, GlobalShortcuts, IpcHandlers
  common/                   Theme (colors, materials, menuBarDark), Config (shell.json), ShellState
  services/                 singletons: Hypr, Apps, Audio, Net, Bt, Notifs, Media, SysInfo, ...
  widgets/                  shared building blocks (GlassPanel, Popover, MacSlider, ...)
  modules/                  menubar, controlcenter, notifications, dock, spotlight,
                            switcher, missioncontrol, osd, dialogs, desktop
config/{gtk-3.0,gtk-4.0,qt6ct,Kvantum,kitty,fastfetch,xdg-desktop-portal}
sddm/macos/                 login screen theme
wallpapers/ + tools/make-wallpapers.py
```

### IPC

Hyprland binds and gestures talk to the shell through
`qs -c macos ipc call <target> <fn>`.

| Target | Functions |
|---|---|
| `missionControl` | `open`, `close`, `toggle` |
| `spotlight` | `open`, `toggle`, `apps`, `clipboard` |
| `desktop` | `show` |
| `controlCenter` | `toggle` |
| `notifications` | `toggle`, `clear`, `dnd` |
| `popup` | `open(name, x)`, `close` |
| `brightness` | `up`, `down` |
| `power` | `shutdown`, `restart`, `logout` |
| `appearance` | `toggle`, `get` |
| `wallpaper` | `reload`, `get` |

Global shortcuts with app id `macos` cover:

- spotlight
- switcherNext, switcherPrev
- missionControl
- controlCenter, notificationCenter
- forceQuit
- shortcuts
- toggleDock
- power
- brightnessUp, brightnessDown

## QML pitfalls found so far

- **Never use `id: list`.** `list` is a QML type keyword, and the id silently
  breaks bindings. The ids used instead are `bannerList`, `menuList` and
  `netList`.
- **`implicitHeight` is read-only on `Column` and `Row`.** Don't assign it.
- **Don't bind a popup's `open` on `screen?.name`.** It causes binding loops.
  Capture the name once instead:
  `Component.onCompleted: screenName = screen?.name ?? ""`.
- **`Quickshell.iconPath(name, true)` returns `""` when an icon is missing.**
  `Apps.icon()` chains fallbacks so no magenta checkerboard appears.

## What has been verified, and what hasn't

Verified in the container:

- Hyprland `--verify-config` reports `config ok`.
- `bash -n` passes for every script.
- `install.sh --no-packages --no-sddm` places every file correctly in a test
  home.
- The shell loads in headless labwc with no QML errors. Screenshots were
  checked for:
  - the menu bar and its menus
  - Control Center, dark and light
  - Notification Center and banners
  - Spotlight and the Apps grid
  - Mission Control
  - the dialogs
  - the Dock with magnification
  - the adaptive menu bar text

The container has no GPU, so real Hyprland never ran. **Nothing below has
been tested:**

- blur
- global shortcuts
- focus grabs
- gestures
- running apps in the Dock
- ⌘Tab with real windows
- Mission Control thumbnails, especially of windows on other workspaces
- hot corners on a real cursor

**Step 1 for whoever continues is a real Hyprland session: fix whatever
breaks.**

## Improvement backlog

Effort: S = an hour or two, M = a day, L = several days or more.

### Shipped behaviour that differs from macOS

- [ ] **⌘H (Hide) uses the same workspace as Minimize.** Hidden apps therefore
  show up as Dock thumbnails. Give Hide its own special workspace that the
  Dock ignores. (S)
- [ ] **Minimize requests from apps are ignored.** Catch Hyprland's minimize
  event and minimize the window from the shell. (S)
- [ ] **⌘Tab commits when ⌘ is released, but only through `Keys.onReleased`.**
  If the shell misses the release, an 8 s fallback timer closes the switcher.
  Add a Hyprland release bind on Super. (S)
- [ ] **⌘` cycles through every window.** It should only cycle the current
  app's windows. (S)
- [ ] **The Dock and ⌘Tab raise only one window of an app.** macOS brings all
  of the app's windows forward. (S)
- [ ] **The pointing-hand cursor is used on shell buttons.** macOS uses the
  arrow there and keeps the hand for links only. (S)
- [ ] **Menus have no press-drag-release.** They also lack arrow keys, Return,
  type-to-select and the blink on selection. (M)
- [ ] **Notifications advertise inline reply, but there is no reply UI.** Add
  the UI or drop the capability. (S)
- [ ] **`shell.json` `dock.showRecents` is not implemented.** (S)
- [ ] **Hot corner actions are fixed.** Make the action configurable per
  corner. (S)
- [ ] **The calendar widget always shows "No events today".** Connect a real
  calendar source. (M)

### Windows

- [ ] **Floating-by-default "macOS mode".** Add edge and corner snapping with
  a preview outline, plus shortcuts for halves and quarters. This is the
  biggest difference in day-to-day feel. (M–L)
- [ ] **Traffic-light title bars for apps without client-side decorations.**
  Use hyprbars, with double-click to zoom and a green-button tiling menu. (M)
- [ ] **No minimize or launch animation.** Approximate the genie and zoom
  effects. (M)
- [ ] **Full-screen apps don't get their own space.** (M)
- [ ] **Inactive windows have the same shadow as the active one.** Make it
  smaller and lighter. (S)
- [ ] **App Exposé** (all windows of the current app). (M)
- [ ] **Stage Manager.** (L)

### Keyboard and input

- [ ] **⌘C/⌘V/⌘S do nothing inside apps.** Translate ⌘ shortcuts to Ctrl,
  either with Hyprland per-key binds or a keyd/xremap style remapper. Include
  ⌘←/→ (line start and end) and ⌥←/→ (word jumps). This is the biggest win for
  muscle memory. (M)
- [ ] **No emoji picker on ⌃⌘Space.** (S–M)
- [ ] **Input source switching uses ⌃⌥Space only.** Offer ⌃Space as an
  option. (S)
- [ ] **No screen zoom on ⌃ + scroll.** Use Hyprland's `cursor:zoom_factor`.
  (S)
- [ ] **No accent menu when holding a letter key.** Needs an input method. (L)

### Look

- [ ] **Font rendering differs from macOS.** Switch to no hinting, grayscale
  antialiasing and slightly heavier text. The current choice is slight
  hinting with RGB subpixel. (S)
- [ ] **The glass is a plain tinted blur.** Add a saturation boost and a
  highlighted rim. (M)
- [ ] **Menu bar icons are Material Symbols.** Draw a small SF-like SVG set
  for the visibly different ones: Wi-Fi, Control Center and battery. (M)
- [ ] **Icon shapes are mixed.** Put non-squircle icons on grey rounded-square
  plates in the Dock, ⌘Tab and Spotlight. (S)
- [ ] **No accent colour picker.** WhiteSur variants exist, so the shell, GTK
  and kitty could all follow one setting. (M)
- [ ] **Light/Dark and Night Shift are manual only.** Add an automatic
  Light/Dark schedule at sunrise and sunset, and a Night Shift schedule. (S)
- [ ] **The wallpaper only changes with Light/Dark.** Add a dynamic
  time-of-day wallpaper. (M)
- [ ] **Theming stops at GTK, Qt and kitty.** Extend it to Firefox (WhiteSur
  Firefox theme), VS Code and Flatpak apps. (M)
- [ ] **Boot isn't styled.** Add a bootloader and Plymouth splash with a logo
  and progress bar. (M)

### Dock

- [ ] **No drag and drop.** Missing: reorder, drag out to remove with a
  "poof", and drop files onto an app to open them with it. (M)
- [ ] **No folder stacks** such as Downloads. (M)
- [ ] **No unread badges or progress on icons.** Read them from the
  LauncherEntry D-Bus API. (M)
- [ ] **No bounce for apps that want attention.** (S)
- [ ] **The Dock can only sit at the bottom.** Add left and right. (S)

### Menu bar and Control Center

- [ ] **App menus are approximations.** Real menus would come from each app
  through DBusMenu, where apps export one. (L)
- [ ] **Control Center modules switch pages.** On macOS they expand in place.
  (M)
- [ ] **Control Center can't be edited.** Missing: adding and removing tiles,
  battery levels of Bluetooth devices, and a keyboard backlight slider. (M)
- [ ] **No ⌘-drag to reorder menu bar icons.** No "Apps Using Significant
  Energy" in the battery menu either. (M)
- [ ] **The menu bar doesn't auto-hide in full screen.** (S)

### Notifications and sound

- [ ] **No system sounds.** Notifications, volume feedback, emptying the Trash
  and alerts are silent. (S)
- [ ] **Up to five banners stack.** Show one with an "N more" stack instead.
  (S)
- [ ] **No desktop widgets, and Notification Center widgets can't be edited.**
  (L)
- [ ] **Focus has only Do Not Disturb.** Add modes such as Work and Sleep. (M)

### Spotlight, screenshots, desktop

- [ ] **Spotlight has no preview pane.** Unit and currency conversion and
  dictionary definitions are missing too. (M)
- [ ] **No screenshot toolbar.** Add a ⇧⌘5 toolbar with recording, and a
  floating thumbnail after each capture. (M)
- [ ] **The desktop has no icons and no right-click menu.** Clicking the
  wallpaper doesn't reveal the desktop either. (M)
- [ ] **No Quick Look.** Add `sushi` to the installer for spacebar preview.
  (S)

### Bigger additions

- [ ] **A System Settings app.** It would edit `shell.json` and `user.lua`.
  (L)
- [ ] **AirDrop-style sharing and a shared clipboard with your phone.** Hook
  KDE Connect into a Share menu and the clipboard. (M)
- [ ] **Session restore.** Reopen windows after logging back in. (L)

### Suggested order

1. Test on real Hyprland and fix what breaks.
2. Quick wins:
   - ⌘ shortcuts inside apps
   - font rendering
   - the Hide fix
   - minimize requests
   - the ⌘Tab release bind
   - the arrow cursor
3. Floating-by-default mode with snapping.
4. Traffic-light title bars.
5. Menu keyboard navigation and press-drag-release.
6. System sounds and icon plates.
7. The System Settings app.
