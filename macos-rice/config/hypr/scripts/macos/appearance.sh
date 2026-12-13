#!/usr/bin/env bash
# macos-rice · Light / Dark appearance for the whole desktop
#   appearance.sh light|dark|toggle   switch and apply everywhere
#   appearance.sh apply               re-apply the saved mode (login)
#   appearance.sh get                 print the current mode
#   appearance.sh wallpaper FILE|reset  use your own wallpaper / back to the default pair
#
# One switch drives: Quickshell (watches the state file), Hyprland borders
# and shadows (reads it on reload), GTK 3/4 + libadwaita, Qt (qt6ct +
# Kvantum), kitty, and the wallpaper (light/dark pair, like macOS dynamic
# wallpapers).
set -uo pipefail

state="$HOME/.config/macos-rice"
file="$state/appearance"
walls="$state/wallpaper"
mkdir -p "$state" "$walls"

mode="$(cat "$file" 2>/dev/null || echo dark)"
[ "$mode" = light ] || mode=dark

case "${1:-apply}" in
    light|dark) mode="$1" ;;
    toggle)     [ "$mode" = dark ] && mode=light || mode=dark ;;
    apply)      ;;
    get)        echo "$mode"; exit 0 ;;
    wallpaper)
        if [ "${2:-}" = reset ] || [ -z "${2:-}" ]; then
            rm -f "$walls/custom"
        else
            ln -sfn "$(realpath "$2")" "$walls/custom"
        fi
        ;;
    *) echo "usage: $0 light|dark|toggle|apply|get|wallpaper FILE|reset" >&2; exit 1 ;;
esac

echo "$mode" > "$file"

# ── Wallpaper ────────────────────────────────────────────────────────────
if [ -e "$walls/custom" ]; then
    ln -sfn "$walls/custom" "$walls/current"
else
    for ext in jpg png webp; do
        if [ -e "$walls/$mode.$ext" ]; then ln -sfn "$walls/$mode.$ext" "$walls/current"; break; fi
    done
fi
# tell the shell (wallpaper, Mission Control, lock screen read "current")
command -v qs >/dev/null && qs -c macos ipc call wallpaper reload >/dev/null 2>&1 &

if [ "$mode" = dark ]; then
    gtk="WhiteSur-Dark"; icons="WhiteSur-dark"; scheme="prefer-dark"; kv="WhiteSurDark"; preferdark=1
else
    gtk="WhiteSur-Light"; icons="WhiteSur-light"; scheme="default"; kv="WhiteSur"; preferdark=0
fi
# Fall back to the plain names some WhiteSur builds use
[ -d "/usr/share/themes/$gtk" ] || [ -d "$HOME/.themes/$gtk" ] || [ -d "$HOME/.local/share/themes/$gtk" ] || {
    [ "$mode" = light ] && gtk="WhiteSur"
}
[ -d "/usr/share/icons/$icons" ] || [ -d "$HOME/.local/share/icons/$icons" ] || icons="WhiteSur"

# ── GTK 3 / 4 ────────────────────────────────────────────────────────────
if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface color-scheme "$scheme"
    gsettings set org.gnome.desktop.interface gtk-theme "$gtk"
    gsettings set org.gnome.desktop.interface icon-theme "$icons"
    gsettings set org.gnome.desktop.interface cursor-theme "WhiteSur-cursors"
    gsettings set org.gnome.desktop.interface cursor-size 24
    gsettings set org.gnome.desktop.interface font-name "Inter 11"
    gsettings set org.gnome.desktop.interface document-font-name "Inter 11"
    gsettings set org.gnome.desktop.interface monospace-font-name "JetBrains Mono 11"
    gsettings set org.gnome.desktop.interface font-antialiasing "rgba"
    gsettings set org.gnome.desktop.interface font-hinting "slight"
    gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:"
fi 2>/dev/null

for ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
    [ -f "$ini" ] || continue
    sed -i -e "s/^gtk-theme-name=.*/gtk-theme-name=$gtk/" \
           -e "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$icons/" \
           -e "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=$preferdark/" "$ini"
done

# libadwaita apps only follow a theme through ~/.config/gtk-4.0/gtk.css
for base in "$HOME/.themes" "$HOME/.local/share/themes" /usr/share/themes; do
    src="$base/$gtk/gtk-4.0"
    if [ -d "$src" ]; then
        mkdir -p "$HOME/.config/gtk-4.0"
        for f in gtk.css gtk-dark.css assets; do
            [ -e "$src/$f" ] && ln -sfn "$src/$f" "$HOME/.config/gtk-4.0/$f"
        done
        break
    fi
done

# ── Qt (qt6ct + Kvantum) ─────────────────────────────────────────────────
if [ -f "$HOME/.config/qt6ct/qt6ct.conf" ]; then
    sed -i "s/^icon_theme=.*/icon_theme=$icons/" "$HOME/.config/qt6ct/qt6ct.conf"
fi
# theme folder names differ between WhiteSur builds
for cand in "$kv" "$( [ "$mode" = dark ] && echo WhiteSur-dark || echo WhiteSur-light )" WhiteSur; do
    if [ -d "/usr/share/Kvantum/$cand" ] || [ -d "$HOME/.config/Kvantum/$cand" ]; then kv="$cand"; break; fi
done
if [ -f "$HOME/.config/Kvantum/kvantum.kvconfig" ]; then
    sed -i "s/^theme=.*/theme=$kv/" "$HOME/.config/Kvantum/kvantum.kvconfig"
fi

# ── kitty ────────────────────────────────────────────────────────────────
if [ -d "$HOME/.config/kitty" ]; then
    ln -sfn "macos-$mode.conf" "$HOME/.config/kitty/current-theme.conf"
    pkill -USR1 -x kitty 2>/dev/null || true
fi

# ── Hyprland (borders, shadows, blur brightness) ─────────────────────────
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ "${1:-apply}" != apply ]; then
    hyprctl reload >/dev/null 2>&1 || true
fi
exit 0
