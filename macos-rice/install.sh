#!/usr/bin/env bash
# macos-rice installer for CachyOS / Arch with Hyprland.
#
#   ./install.sh               install packages, configs, theme, wallpapers
#   ./install.sh --no-packages only copy the configuration
#   ./install.sh --no-sddm     leave the login screen alone
#   ./install.sh -y            don't ask before installing packages
#
# Existing configs that get replaced are moved to
# ~/.config/macos-rice-backup-<date>/ first. Your own hypr/user.lua and
# macos-rice/shell.json are never overwritten.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(dirname "$here")"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
backup="$cfg/macos-rice-backup-$(date +%Y%m%d-%H%M%S)"

do_packages=1
do_sddm=1
yes=""
for arg in "$@"; do
    case "$arg" in
        --no-packages) do_packages=0 ;;
        --no-sddm)     do_sddm=0 ;;
        -y|--yes)      yes="--noconfirm" ;;
        -h|--help)     sed -n '2,12p' "$0"; exit 0 ;;
        *) echo "unknown option: $arg" >&2; exit 1 ;;
    esac
done

bold=$'\e[1m'; blue=$'\e[34m'; green=$'\e[32m'; yellow=$'\e[33m'; reset=$'\e[0m'
step() { printf '\n%s==>%s %s%s%s\n' "$blue" "$reset" "$bold" "$*" "$reset"; }
ok()   { printf '  %s✓%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '  %s!%s %s\n' "$yellow" "$reset" "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not root (sudo is used where needed)." >&2; exit 1; }

# ── Packages ──────────────────────────────────────────────────────────────
repo_pkgs=(
    # compositor & session
    hyprland hypridle hyprlock hyprsunset xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    quickshell qt6-declarative qt6-svg qt6-imageformats qt6-wayland qt6-5compat
    polkit gnome-keyring uwsm
    # services the shell talks to
    pipewire wireplumber pipewire-pulse networkmanager bluez bluez-utils upower power-profiles-daemon
    kdeconnect brightnessctl ddcutil playerctl
    # tools
    grim slurp wl-clipboard cliphist satty libnotify jq fd zenity fastfetch curl
    # apps that fit the look
    kitty nautilus gnome-text-editor loupe file-roller
    # theming
    qt6ct kvantum nwg-look
    # fonts
    inter-font ttf-jetbrains-mono noto-fonts noto-fonts-emoji ttf-nerd-fonts-symbols-mono
    # login screen
    sddm
)
aur_pkgs=(
    whitesur-gtk-theme whitesur-icon-theme whitesur-cursor-theme-git kvantum-theme-whitesur-git
    ttf-material-symbols-variable-git
)

install_packages() {
    step "Installing packages"
    local missing=()
    for p in "${repo_pkgs[@]}"; do
        pacman -Qq "$p" &>/dev/null || missing+=("$p")
    done
    if [ ${#missing[@]} -gt 0 ]; then
        # Some names differ between Arch and CachyOS repos: install what exists.
        local available=()
        for p in "${missing[@]}"; do
            if pacman -Si "$p" &>/dev/null; then available+=("$p"); else warn "not in the repos, skipped: $p"; fi
        done
        [ ${#available[@]} -eq 0 ] || sudo pacman -S --needed $yes "${available[@]}"
    fi
    ok "repository packages"

    local helper=""
    for h in paru yay; do command -v "$h" &>/dev/null && { helper="$h"; break; }; done
    if [ -n "$helper" ]; then
        local aur_missing=()
        for p in "${aur_pkgs[@]}"; do
            pacman -Qq "$p" &>/dev/null || pacman -Qq "${p%-git}" &>/dev/null || aur_missing+=("$p")
        done
        [ ${#aur_missing[@]} -eq 0 ] || "$helper" -S --needed $yes "${aur_missing[@]}" || warn "some AUR packages failed, falling back below"
        ok "AUR packages via $helper"
    else
        warn "no AUR helper (paru/yay) found, using the fallbacks below"
    fi

    # Material Symbols (the icon font standing in for SF Symbols)
    if ! fc-list | grep -qi "Material Symbols Rounded"; then
        mkdir -p "$data/fonts"
        curl -fsSL -o "$data/fonts/MaterialSymbolsRounded.ttf" \
            "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL,GRAD,opsz,wght%5D.ttf" \
            && fc-cache -f "$data/fonts" >/dev/null && ok "Material Symbols Rounded font" \
            || warn "could not download Material Symbols Rounded — install ttf-material-symbols-variable-git"
    fi

    # WhiteSur themes straight from upstream if the AUR route didn't work
    local tmp
    if ! ls /usr/share/themes "$HOME/.themes" "$data/themes" 2>/dev/null | grep -q '^WhiteSur'; then
        tmp="$(mktemp -d)"
        git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme "$tmp/gtk" \
            && "$tmp/gtk/install.sh" -c dark -c light -l --round --nautilus glassy \
            && ok "WhiteSur GTK theme (upstream)" || warn "WhiteSur GTK theme failed"
        rm -rf "$tmp"
    fi
    if ! ls /usr/share/icons "$data/icons" 2>/dev/null | grep -q '^WhiteSur'; then
        tmp="$(mktemp -d)"
        git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme "$tmp/icons" \
            && "$tmp/icons/install.sh" -b && ok "WhiteSur icons (upstream)" || warn "WhiteSur icons failed"
        rm -rf "$tmp"
    fi
    if ! ls /usr/share/icons "$data/icons" 2>/dev/null | grep -q '^WhiteSur-cursors'; then
        tmp="$(mktemp -d)"
        git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors "$tmp/cursors" \
            && (cd "$tmp/cursors" && ./install.sh) && ok "WhiteSur cursors (upstream)" || warn "WhiteSur cursors failed"
        rm -rf "$tmp"
    fi
    if ! ls /usr/share/Kvantum "$cfg/Kvantum" 2>/dev/null | grep -q '^WhiteSur'; then
        tmp="$(mktemp -d)"
        git clone --depth 1 https://github.com/vinceliuice/WhiteSur-kde "$tmp/kde" \
            && mkdir -p "$cfg/Kvantum" && cp -r "$tmp/kde/Kvantum/"WhiteSur* "$cfg/Kvantum/" \
            && ok "WhiteSur Kvantum (upstream)" || warn "WhiteSur Kvantum failed"
        rm -rf "$tmp"
    fi

    step "Enabling services"
    for svc in NetworkManager bluetooth power-profiles-daemon; do
        systemctl list-unit-files "$svc.service" &>/dev/null && sudo systemctl enable --now "$svc.service" &>/dev/null \
            && ok "$svc" || warn "could not enable $svc"
    done
    # ddcutil (external monitor brightness) needs the i2c-dev module
    echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null && sudo modprobe i2c-dev 2>/dev/null || true
    sudo usermod -aG i2c "$USER" 2>/dev/null || true
}

# ── Configuration ─────────────────────────────────────────────────────────
place() {   # place SRC DEST — copy, backing up whatever was there
    local src="$1" dest="$2"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        mkdir -p "$backup/$(dirname "${dest#"$cfg"/}")"
        mv "$dest" "$backup/${dest#"$cfg"/}"
    fi
    mkdir -p "$(dirname "$dest")"
    cp -a "$src" "$dest"
}

install_configs() {
    step "Installing configuration"
    local c="$here/config"

    place "$c/hypr/hyprland.lua"     "$cfg/hypr/hyprland.lua"
    place "$c/hypr/hypridle.conf"    "$cfg/hypr/hypridle.conf"
    place "$c/hypr/hyprlock.conf"    "$cfg/hypr/hyprlock.conf"
    place "$c/hypr/scripts/macos"    "$cfg/hypr/scripts/macos"
    [ -e "$cfg/hypr/user.lua" ] || cp "$c/hypr/user.lua" "$cfg/hypr/user.lua"
    # Hyprland ≥ 0.55 reads hyprland.lua; an old hyprland.conf next to it is ignored
    [ -e "$cfg/hypr/hyprland.conf" ] && { mkdir -p "$backup/hypr"; mv "$cfg/hypr/hyprland.conf" "$backup/hypr/"; }
    ok "Hyprland (your settings go in ~/.config/hypr/user.lua)"

    # this repo's scripts (Bluetooth auto-connect, journal reminder, VPN, …)
    mkdir -p "$cfg/hypr/scripts"
    for s in "$repo"/*.sh; do
        [ -f "$s" ] && install -m 755 "$s" "$cfg/hypr/scripts/$(basename "$s")"
    done
    ok "helper scripts → ~/.config/hypr/scripts"

    place "$c/quickshell/macos" "$cfg/quickshell/macos"
    ok "Quickshell shell (qs -c macos)"

    place "$c/kitty" "$cfg/kitty"
    for d in gtk-3.0 gtk-4.0; do place "$c/$d/settings.ini" "$cfg/$d/settings.ini"; done
    place "$c/qt6ct/qt6ct.conf" "$cfg/qt6ct/qt6ct.conf"
    place "$c/Kvantum/kvantum.kvconfig" "$cfg/Kvantum/kvantum.kvconfig"
    place "$c/fastfetch/config.jsonc" "$cfg/fastfetch/config.jsonc"
    place "$c/xdg-desktop-portal/hyprland-portals.conf" "$cfg/xdg-desktop-portal/hyprland-portals.conf"
    ok "kitty, GTK, Qt, fastfetch, portals"

    mkdir -p "$cfg/macos-rice/wallpaper"
    cp "$here"/wallpapers/*.jpg "$cfg/macos-rice/wallpaper/"
    [ -e "$cfg/macos-rice/shell.json" ] || cp "$c/macos-rice/shell.json" "$cfg/macos-rice/shell.json"
    [ -e "$cfg/macos-rice/appearance" ] || echo dark > "$cfg/macos-rice/appearance"
    ok "wallpapers and shell settings → ~/.config/macos-rice"

    # Sounds like a Mac: screenshot shutter
    mkdir -p "$data/sounds"
    [ -e /usr/share/sounds/freedesktop/stereo/camera-shutter.oga ] || warn "install sound-theme-freedesktop for the screenshot sound"

    "$cfg/hypr/scripts/macos/appearance.sh" apply || true
    ok "appearance applied ($(cat "$cfg/macos-rice/appearance"))"
}

install_sddm() {
    step "Login screen (SDDM)"
    sudo mkdir -p /usr/share/sddm/themes
    sudo rm -rf /usr/share/sddm/themes/macos
    sudo cp -r "$here/sddm/macos" /usr/share/sddm/themes/macos
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=macos\nCursorTheme=WhiteSur-cursors\nCursorSize=24\n\n[General]\nGreeterEnvironment=QT_WAYLAND_SHELL_INTEGRATION=layer-shell\n' \
        | sudo tee /etc/sddm.conf.d/10-macos-rice.conf >/dev/null
    # the user picture shown at login (and on the lock screen)
    if [ -f "$HOME/.face" ]; then
        sudo mkdir -p /var/lib/AccountsService/icons
        sudo cp "$HOME/.face" "/var/lib/AccountsService/icons/$USER" 2>/dev/null || true
    fi
    ok "theme 'macos' selected"
    systemctl is-enabled sddm &>/dev/null || warn "SDDM isn't your display manager; enable it with: sudo systemctl enable sddm"
}

echo "${bold}macos-rice${reset} — a macOS-style Hyprland desktop"
if [ $do_packages -eq 1 ]; then
    command -v pacman >/dev/null || { echo "pacman not found: this installer is for CachyOS/Arch. Use --no-packages." >&2; exit 1; }
    install_packages
fi
install_configs
[ $do_sddm -eq 1 ] && install_sddm

step "Done"
[ -d "$backup" ] && echo "  Previous configs were moved to $backup"
cat <<MSG
  Log out and pick "Hyprland" at the login screen (or run: Hyprland).
  If Hyprland is already running: hyprctl reload, then: qs -c macos -d

  ⌘ is the Super key:  ⌘Space Spotlight · ⌘Tab apps · ⌃⌘↑ Mission Control
  ⌘A Control Center · ⌘N Notification Center · ⌥⌃⌘A Dark/Light · ⌘/ in Help for all shortcuts
  Personal settings: ~/.config/hypr/user.lua and ~/.config/macos-rice/shell.json
MSG
