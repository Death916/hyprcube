pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color bg: "#121212"
    readonly property color bgSubtle: "#1c1c1c"
    readonly property color fg: "#e8e8e8"
    readonly property color fgSubtle: "#8f8f8f"

    readonly property string fontFamily: "Sans Serif"
    readonly property int fontSizeLarge: 15

    readonly property int radius: 8

    readonly property string backdrop: "dim"
    readonly property real backdropDim: 0.55
    readonly property string wallpaper: ""
}
