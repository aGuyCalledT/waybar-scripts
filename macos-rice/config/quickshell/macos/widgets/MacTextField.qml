import QtQuick
import qs.common

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property bool password: false
    signal accepted

    implicitWidth: 220
    implicitHeight: 28
    radius: 7
    color: Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : "white"
    border.width: input.activeFocus ? 3 : 1
    border.color: input.activeFocus ? Theme.withAlpha(Theme.accent, 0.55) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.14))

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 9
        anchors.rightMargin: 9
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.label
        selectionColor: Theme.withAlpha(Theme.accent, 0.4)
        selectedTextColor: Theme.label
        font.family: Theme.font
        font.pixelSize: Theme.textMd
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        passwordCharacter: "●"
        clip: true
        onAccepted: root.accepted()

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text.length === 0
            text: root.placeholder
            color: Theme.tertiaryLabel
            font: input.font
        }
    }
}
