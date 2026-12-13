pragma ComponentBehavior: Bound

import QtQuick
import qs.common
import qs.services
import qs.widgets

// Weather (medium): a blue sky gradient card with the current conditions
// and the next hours.
WidgetCard {
    id: root

    background: Rectangle {
        id: sky
        anchors.fill: parent
        radius: Theme.radiusNotification
        readonly property bool night: Weather.icon.indexOf("night") >= 0
        readonly property bool grey: ["cloud", "foggy", "rainy", "weather_mix", "thunderstorm", "weather_snowy"].includes(Weather.icon)
        gradient: Gradient {
            GradientStop { position: 0; color: sky.night ? "#0B1A3A" : sky.grey ? "#5B6D82" : "#2E7BD6" }
            GradientStop { position: 1; color: sky.night ? "#26375F" : sky.grey ? "#8494A6" : "#6FB1F0" }
        }
        opacity: 0.92
    }

    Column {
        width: parent.width
        spacing: 12

        Item {
            id: top
            width: parent.width
            height: 64
            Column {
                Row {
                    spacing: 3
                    Label {
                        text: Weather.location || "Weather"
                        bold: true
                        color: "white"
                    }
                    Icon {
                        name: "near_me"
                        fill: 1
                        size: 12
                        color: "white"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                Label {
                    text: Weather.temp + "°"
                    size: 38
                    weightValue: Font.Light
                    font.family: Theme.fontDisplay
                    color: "white"
                }
            }
            Column {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 1
                Icon {
                    anchors.right: parent.right
                    name: Weather.icon
                    fill: 1
                    size: 20
                    color: "white"
                }
                Label {
                    anchors.right: parent.right
                    text: Weather.condition
                    size: Theme.textSm
                    bold: true
                    color: "white"
                }
                Label {
                    anchors.right: parent.right
                    text: "H:" + Weather.high + "°  L:" + Weather.low + "°"
                    size: Theme.textSm
                    color: "white"
                }
            }
        }

        Row {
            id: hours
            width: parent.width
            height: 54
            Repeater {
                model: Weather.hourly
                Column {
                    required property var modelData
                    width: hours.width / Math.max(1, Weather.hourly.length)
                    spacing: 3
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.time
                        size: Theme.textXs
                        bold: true
                        color: Qt.rgba(1, 1, 1, 0.8)
                    }
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: parent.modelData.icon
                        fill: 1
                        size: 18
                        color: "white"
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.temp + "°"
                        size: Theme.textSm
                        bold: true
                        color: "white"
                    }
                }
            }
        }
    }
}
