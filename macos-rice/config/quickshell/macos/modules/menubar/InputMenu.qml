pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

Popover {
    id: root
    name: "input"
    panelWidth: 240

    MenuList {
        width: root.panelWidth - root.padding * 2
        items: {
            const list = KbLayout.layouts.map((l, i) => ({
                text: l.toUpperCase() + "  ·  " + ({ de: "German", us: "U.S.", gb: "British", fr: "French", es: "Spanish", it: "Italian", ru: "Russian", cn: "Chinese" }[l] ?? l),
                checked: KbLayout.short.toLowerCase() === l || (l === "gb" && KbLayout.short === "GB"),
                action: () => KbLayout.select(i)
            }));
            list.push({ separator: true });
            list.push({ text: "Next Input Source", shortcut: "⌃⌥Space", action: () => KbLayout.next() });
            list.push({ text: "Keyboard Settings…", action: () => Quickshell.execDetached(["sh", "-c", "xdg-open ~/.config/hypr/user.lua"]) });
            return list;
        }
    }
}
