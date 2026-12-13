pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.services
import qs.widgets

Column {
    id: root
    property bool showBack: false
    signal back
    spacing: 2
    width: parent ? parent.width : 280

    PageHeader {
        width: parent.width
        title: "Sound"
        showSwitch: false
        showBack: root.showBack
        onBack: root.back()
    }

    MacSlider {
        x: 8
        width: parent.width - 16
        icon: Audio.volumeIcon(Audio.volume, Audio.muted)
        value: Audio.muted ? 0 : Audio.volume
        onMoved: v => Audio.setVolume(v)
    }
    Item { width: 1; height: 4 }
    Separator { width: parent.width - 16; x: 8 }

    SectionLabel { text: "Output" }
    Repeater {
        model: Audio.sinks
        delegate: ListRow {
            required property var modelData
            width: root.width
            icon: Audio.iconOf(modelData)
            title: Audio.nameOf(modelData)
            active: Audio.sink === modelData
            onClicked: Audio.setSink(modelData)
        }
    }

    SectionLabel { text: "Input"; visible: Audio.sources.length > 0 }
    Repeater {
        model: Audio.sources
        delegate: ListRow {
            required property var modelData
            width: root.width
            icon: "mic"
            title: Audio.nameOf(modelData)
            active: Audio.source === modelData
            onClicked: Audio.setSource(modelData)
        }
    }

    Separator { width: parent.width - 16; x: 8 }
    LinkRow {
        width: parent.width
        text: "Sound Settings…"
        onClicked: {
            ShellState.close();
            Quickshell.execDetached(["sh", "-c", "pavucontrol || pwvucontrol"]);
        }
    }
}
