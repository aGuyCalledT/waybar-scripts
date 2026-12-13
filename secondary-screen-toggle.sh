#!/bin/bash
# Turns the secondary monitor on or off.
# Hyprland 0.55+ is configured in Lua and has no `hyprctl keyword` any more,
# so the monitor rule goes through `hyprctl eval`; older versions still get
# the keyword call.

MONITOR="DP-2"
MODE="2560x1440@170.0"
POSITION="0x0"
SCALE="1.0"

if hyprctl monitors | grep -q "Monitor $MONITOR"; then
    hyprctl eval "hl.monitor({ output = \"$MONITOR\", disabled = true })" >/dev/null 2>&1 \
        || hyprctl keyword monitor "$MONITOR, disable"
    notify-send -i "preferences-desktop-display" "Monitor Toggle" "Monitor ($MONITOR) turned off"
else
    hyprctl eval "hl.monitor({ output = \"$MONITOR\", mode = \"$MODE\", position = \"$POSITION\", scale = $SCALE })" >/dev/null 2>&1 \
        || hyprctl keyword monitor "$MONITOR, $MODE, $POSITION, $SCALE"
    notify-send -i "preferences-desktop-display" "Monitor Toggle" "Monitor ($MONITOR) turned on"
fi
