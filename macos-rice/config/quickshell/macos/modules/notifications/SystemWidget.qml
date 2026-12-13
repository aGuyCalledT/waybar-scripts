pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.common
import qs.services
import qs.widgets

// "Batteries"-style widget, extended with CPU / memory / disk rings.
WidgetCard {
    id: root

    Component.onCompleted: SysInfo.watching = true

    Row {
        width: parent.width
        Repeater {
            model: [
                Battery.available ? { label: Battery.percent + "%", value: Battery.level, icon: Battery.charging ? "bolt" : "laptop_mac", color: Battery.low ? Theme.red : Theme.green } : null,
                { label: Math.round(SysInfo.cpuUsage * 100) + "%", value: SysInfo.cpuUsage, icon: "memory", color: Theme.blue },
                { label: Math.round(SysInfo.memUsage * 100) + "%", value: SysInfo.memUsage, icon: "memory_alt", color: Theme.purple },
                { label: Math.round(SysInfo.diskUsage * 100) + "%", value: SysInfo.diskUsage, icon: "hard_drive", color: Theme.orange }
            ].filter(x => x !== null)
            Item {
                id: ring
                required property var modelData
                width: parent.width / (Battery.available ? 4 : 3)
                height: 86
                Shape {
                    id: shape
                    width: 58
                    height: 58
                    anchors.horizontalCenter: parent.horizontalCenter
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 5.5
                        strokeColor: Theme.fill
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 29; centerY: 29; radiusX: 26; radiusY: 26; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeWidth: 5.5
                        strokeColor: ring.modelData.color
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 29; centerY: 29; radiusX: 26; radiusY: 26; startAngle: -90; sweepAngle: Math.max(0.5, 360 * Math.min(1, ring.modelData.value)) }
                    }
                }
                Icon {
                    anchors.centerIn: shape
                    name: ring.modelData.icon
                    fill: 1
                    size: 20
                    color: Theme.label
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    text: ring.modelData.label
                    size: Theme.textMd
                    bold: true
                    font.features: ({ "tnum": 1 })
                }
            }
        }
    }
}
