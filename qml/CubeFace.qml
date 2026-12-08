import QtQuick
import Quickshell.Wayland

Item {
    id: root

    property var face: null
    property bool active: false

    readonly property var monitor: face ? face.monitor : null
    readonly property real monitorWidth: monitor && monitor.width > 0 ? monitor.width : 1920
    readonly property real monitorHeight: monitor && monitor.height > 0 ? monitor.height : 1080
    readonly property real sourceScale: width / monitorWidth

    Rectangle {
        anchors.fill: parent
        color: CubeTheme.bg
    }

    Repeater {
        model: root.face && root.face.windows ? root.face.windows.length : 0

        Item {
            id: slot
            required property int index

            readonly property var spec: root.face.windows[index]

            x: spec.x * root.sourceScale
            y: spec.y * root.sourceScale
            width: Math.max(16, spec.width * root.sourceScale)
            height: Math.max(16, spec.height * root.sourceScale)
            z: index

            Rectangle {
                anchors.fill: parent
                color: CubeTheme.bgSubtle
                border.color: Qt.rgba(CubeTheme.fg.r, CubeTheme.fg.g, CubeTheme.fg.b, 0.18)
                border.width: 1
                clip: true

                ScreencopyView {
                    id: capture
                    anchors.fill: parent
                    captureSource: slot.spec.toplevel
                    live: root.active
                    paintCursor: false
                    visible: captureSource !== null && hasContent
                }

                Text {
                    anchors.centerIn: parent
                    visible: !capture.visible
                    text: slot.spec.title || "Window"
                    font.family: CubeTheme.fontFamily
                    font.pixelSize: Math.max(12, Math.min(22, slot.height * 0.12))
                    font.bold: true
                    color: CubeTheme.fg
                    elide: Text.ElideRight
                    width: Math.max(0, parent.width - 24)
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !root.face || root.face.windows.length === 0
        text: "Empty workspace"
        font.family: CubeTheme.fontFamily
        font.pixelSize: 28
        color: CubeTheme.fgSubtle
        opacity: 0.4
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        implicitWidth: faceLabel.implicitWidth + 24
        implicitHeight: faceLabel.implicitHeight + 12
        radius: CubeTheme.radius
        color: Qt.rgba(CubeTheme.bg.r, CubeTheme.bg.g, CubeTheme.bg.b, 0.82)

        Text {
            id: faceLabel
            anchors.centerIn: parent
            text: root.face ? root.face.label : ""
            font.family: CubeTheme.fontFamily
            font.pixelSize: CubeTheme.fontSizeLarge
            font.bold: true
            color: CubeTheme.fg
        }
    }
}
