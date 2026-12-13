pragma ComponentBehavior: Bound

import QtQuick
import qs.common
import qs.services
import qs.widgets

// Month calendar like the macOS "Calendar (medium)" widget: big red weekday
// and date on the left, the month grid on the right.
WidgetCard {
    id: root
    property int monthOffset: 0
    readonly property date today: Time.now
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    // Monday first unless the locale says Sunday
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7

    Row {
        width: parent.width
        spacing: 14

        Column {
            width: 104
            spacing: 0
            Label {
                text: Qt.formatDate(root.today, "dddd").toUpperCase()
                color: Theme.red
                size: Theme.textSm
                bold: true
            }
            Label {
                text: root.today.getDate()
                size: 44
                weightValue: Font.Light
                font.family: Theme.fontDisplay
            }
            Item { width: 1; height: 8 }
            Label {
                width: parent.width
                text: "No events today"
                size: Theme.textSm
                color: Theme.secondaryLabel
                wrapMode: Text.Wrap
            }
        }

        Column {
            width: parent.width - 104 - 14
            spacing: 4

            Item {
                width: parent.width
                height: 18
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDate(root.shown, "MMMM").toUpperCase() + (root.shown.getFullYear() !== root.today.getFullYear() ? " " + root.shown.getFullYear() : "")
                    color: root.monthOffset === 0 ? Theme.red : Theme.label
                    size: Theme.textXs
                    bold: true
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Repeater {
                        model: [["chevron_left", -1], ["circle", 0], ["chevron_right", 1]]
                        Icon {
                            required property var modelData
                            name: modelData[0]
                            size: modelData[1] === 0 ? 8 : 16
                            fill: 1
                            width: 18
                            height: 18
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            color: Theme.secondaryLabel
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.monthOffset = parent.modelData[1] === 0 ? 0 : root.monthOffset + parent.modelData[1]
                            }
                        }
                    }
                }
            }

            Grid {
                id: grid
                columns: 7
                width: parent.width
                readonly property real cell: width / 7

                Repeater {
                    model: 7
                    Label {
                        required property int index
                        width: grid.cell
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(new Date(2026, 0, 4 + (root.firstDay + index) % 7), "ddd").charAt(0)
                        size: 10
                        bold: true
                        color: Theme.secondaryLabel
                    }
                }
                Repeater {
                    model: 42
                    Item {
                        id: cellItem
                        required property int index
                        readonly property int lead: (root.shown.getDay() - root.firstDay + 7) % 7
                        readonly property date day: new Date(root.shown.getFullYear(), root.shown.getMonth(), index - lead + 1)
                        readonly property bool inMonth: day.getMonth() === root.shown.getMonth()
                        readonly property bool isToday: day.toDateString() === root.today.toDateString()
                        readonly property bool weekend: day.getDay() === 0 || day.getDay() === 6
                        width: grid.cell
                        height: 19
                        visible: index < 35 || lead + new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 0).getDate() > 35
                        Rectangle {
                            anchors.centerIn: parent
                            width: 19
                            height: 19
                            radius: 9.5
                            color: Theme.red
                            visible: cellItem.isToday
                        }
                        Label {
                            anchors.centerIn: parent
                            text: cellItem.day.getDate()
                            size: 10.5
                            bold: cellItem.isToday
                            font.features: ({ "tnum": 1 })
                            color: cellItem.isToday ? "white" : !cellItem.inMonth ? Theme.tertiaryLabel : cellItem.weekend ? Theme.secondaryLabel : Theme.label
                        }
                    }
                }
            }
        }
    }
}
