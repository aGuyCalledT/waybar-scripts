#!/usr/bin/env bash
# macos-rice · screenshots, the macOS way
#   screenshot.sh screen  — ⇧⌘3  whole focused display
#   screenshot.sh area    — ⇧⌘4  drag a region
#   screenshot.sh window  — ⇧⌘5  the frontmost window
#   screenshot.sh edit    — ⇧⌘6  region, then annotate (satty/swappy)
# Saves to ~/Pictures/Screenshots, copies to the clipboard, plays the
# shutter sound and shows a notification with a preview.
set -euo pipefail

pictures="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")"
dir="$pictures/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot $(date '+%Y-%m-%d at %H.%M.%S').png"

slurp_area() {
    slurp -d -b '#00000033' -c '#ffffffdd' -s '#ffffff14' -w 1 -B '#00000000'
}

case "${1:-area}" in
    screen)
        mon="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
        grim -o "$mon" "$file"
        ;;
    area)
        geom="$(slurp_area)" || exit 0
        grim -g "$geom" "$file"
        ;;
    window)
        geom="$(hyprctl activewindow -j | jq -r 'if .at then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else empty end')"
        [ -n "$geom" ] || exit 0
        grim -g "$geom" "$file"
        ;;
    edit)
        geom="$(slurp_area)" || exit 0
        if command -v satty >/dev/null; then
            grim -g "$geom" - | satty --filename - --output-filename "$file" --early-exit --copy-command wl-copy
        elif command -v swappy >/dev/null; then
            grim -g "$geom" - | swappy -f - -o "$file"
        else
            grim -g "$geom" "$file"
        fi
        [ -f "$file" ] || exit 0
        ;;
    *)
        echo "usage: $0 screen|area|window|edit" >&2
        exit 1
        ;;
esac

wl-copy --type image/png < "$file"

for s in /usr/share/sounds/freedesktop/stereo/camera-shutter.oga \
         /usr/share/sounds/freedesktop/stereo/screen-capture.oga; do
    if [ -f "$s" ]; then (pw-play "$s" >/dev/null 2>&1 &) ; break; fi
done

(
    action="$(notify-send -a "Screenshot" -i "$file" -h "string:image-path:$file" \
        --action=open=Open --action=folder="Show in Folder" --wait \
        "Screenshot" "Saved to Screenshots and copied to the clipboard" || true)"
    case "$action" in
        open)   xdg-open "$file" ;;
        folder) xdg-open "$dir" ;;
    esac
) &
