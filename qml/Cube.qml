import QtQuick
import QtQuick3D
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    property var modelData: null
    screen: modelData || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: CubeState.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "cube"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: true
    mask: CubeState.opened ? null : emptyMask

    Region { id: emptyMask }

    BackgroundEffect.blurRegion: root.backdropMode === "dim" && CubeState.opened ? backdropBlur : null

    Region {
        id: backdropBlur
        item: root.contentItem
    }

    readonly property var monitor: screen
    readonly property real monitorWidth: monitor && monitor.width > 0 ? monitor.width : 1920
    readonly property real monitorHeight: monitor && monitor.height > 0 ? monitor.height : 1080
    readonly property real texScale: Math.min(1, 1920 / Math.max(1, monitorWidth))
    readonly property real faceW: Math.max(1, Math.round(monitorWidth * texScale))
    readonly property real faceH: Math.max(1, Math.round(monitorHeight * texScale))

    readonly property real sceneW: 1300
    readonly property real sceneH: sceneW * faceH / faceW

    readonly property string backdropMode: {
        let mode = "";
        try {
            mode = String(CubeTheme.backdrop || "");
        } catch (e) {
            mode = "";
        }
        return mode === "transparent" || mode === "solid" || mode === "wallpaper" ? mode : "dim";
    }

    readonly property real backdropLevel: {
        let level = NaN;
        try {
            level = Number(CubeTheme.backdropDim);
        } catch (e) {
            level = NaN;
        }
        return isFinite(level) ? Math.max(0, Math.min(1, level)) : 0.55;
    }

    readonly property string wallpaperOverride: {
        let path = "";
        try {
            path = String(CubeTheme.wallpaper || "");
        } catch (e) {
            path = "";
        }
        return path;
    }

    property string discoveredWallpaper: ""
    readonly property string wallpaperSource: wallpaperOverride !== "" ? wallpaperOverride : discoveredWallpaper
    readonly property bool hasBackdrop: backdropMode === "solid" || backdropMode === "dim"
        || (backdropMode === "wallpaper" && wallpaperSource !== "")

    function parseWallpaperQuery(text) {
        let prefix = "currently displaying: image: ";
        let want = monitor && monitor.name ? String(monitor.name) : "";
        let lines = String(text).split("\n");
        let fallback = "";
        for (let i = 0; i < lines.length; i++) {
            let marker = lines[i].indexOf(prefix);
            if (marker < 0) continue;
            let path = lines[i].slice(marker + prefix.length).trim();
            if (path === "") continue;
            if (want !== "" && lines[i].indexOf(want + ":") >= 0) return path;
            if (fallback === "") fallback = path;
        }
        return fallback;
    }

    function refreshWallpaper() {
        if (backdropMode !== "wallpaper" || wallpaperOverride !== "" || wallpaperQuery.running) return;
        wallpaperQuery.running = true;
    }

    Component.onCompleted: refreshWallpaper()

    Connections {
        target: CubeState
        function onOpenedChanged() {
            if (CubeState.opened) root.refreshWallpaper();
        }
    }

    Process {
        id: wallpaperQuery
        command: ["sh", "-c", "awww query 2>/dev/null || swww query 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                let path = root.parseWallpaperQuery(text);
                if (path !== "") root.discoveredWallpaper = path;
            }
        }
    }

    Item {
        id: sourceHost
        width: root.faceW
        height: root.faceH
        visible: CubeState.opened
        x: -root.faceW - 64

        CubeFace {
            id: faceSlot0
            width: root.faceW
            height: root.faceH
            face: CubeState.faces.length > 0 ? CubeState.faces[0] : null
            active: CubeState.opened && CubeState.frontIndex === 0
        }

        CubeFace {
            id: faceSlot1
            width: root.faceW
            height: root.faceH
            face: CubeState.faces.length > 1 ? CubeState.faces[1] : null
            active: CubeState.opened && CubeState.frontIndex === 1
        }

        CubeFace {
            id: faceSlot2
            width: root.faceW
            height: root.faceH
            face: CubeState.faces.length > 2 ? CubeState.faces[2] : null
            active: CubeState.opened && CubeState.frontIndex === 2
        }

        CubeFace {
            id: faceSlot3
            width: root.faceW
            height: root.faceH
            face: CubeState.faces.length > 3 ? CubeState.faces[3] : null
            active: CubeState.opened && CubeState.frontIndex === 3
        }
    }

    Item {
        id: backdrop
        anchors.fill: parent
        visible: root.hasBackdrop
        opacity: CubeState.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
        }

        Image {
            anchors.fill: parent
            visible: root.backdropMode === "wallpaper" && root.wallpaperSource !== ""
            source: root.backdropMode === "wallpaper" ? root.wallpaperSource : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
        }

        Rectangle {
            anchors.fill: parent
            color: CubeTheme.bg
            opacity: root.backdropMode === "solid" ? 1 : root.backdropLevel
        }
    }

    View3D {
        id: view
        anchors.fill: parent
        visible: CubeState.opened

        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.High
        }

        PerspectiveCamera {
            id: camera
            fieldOfView: 50
            position: Qt.vector3d(0, 0, root.cameraDistance)
        }

        Node {
            id: tiltRig
            eulerRotation.x: root.pitchTilt

            Node {
                id: hull

                property real spin: -(CubeState.startIndex + CubeState.stepCount) * 90

                eulerRotation.y: spin + root.dragYaw

                Behavior on spin {
                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                }

                Node {
                    eulerRotation.y: 0
                    Model {
                        source: "#Rectangle"
                        position: Qt.vector3d(0, 0, root.sceneW / 2)
                        scale: Qt.vector3d(root.sceneW / 100, root.sceneH / 100, 1)
                        materials: PrincipledMaterial {
                            lighting: PrincipledMaterial.NoLighting
                            cullMode: Material.NoCulling
                            alphaMode: PrincipledMaterial.Blend
                            opacity: root.faceOpacity
                            baseColor: root.faceShade(0)
                            baseColorMap: Texture {
                                sourceItem: faceSlot0
                                generateMipmaps: true
                            }
                        }
                    }
                }

                Node {
                    eulerRotation.y: 90
                    Model {
                        source: "#Rectangle"
                        position: Qt.vector3d(0, 0, root.sceneW / 2)
                        scale: Qt.vector3d(root.sceneW / 100, root.sceneH / 100, 1)
                        materials: PrincipledMaterial {
                            lighting: PrincipledMaterial.NoLighting
                            cullMode: Material.NoCulling
                            alphaMode: PrincipledMaterial.Blend
                            opacity: root.faceOpacity
                            baseColor: root.faceShade(1)
                            baseColorMap: Texture {
                                sourceItem: faceSlot1
                                generateMipmaps: true
                            }
                        }
                    }
                }

                Node {
                    eulerRotation.y: 180
                    Model {
                        source: "#Rectangle"
                        position: Qt.vector3d(0, 0, root.sceneW / 2)
                        scale: Qt.vector3d(root.sceneW / 100, root.sceneH / 100, 1)
                        materials: PrincipledMaterial {
                            lighting: PrincipledMaterial.NoLighting
                            cullMode: Material.NoCulling
                            alphaMode: PrincipledMaterial.Blend
                            opacity: root.faceOpacity
                            baseColor: root.faceShade(2)
                            baseColorMap: Texture {
                                sourceItem: faceSlot2
                                generateMipmaps: true
                            }
                        }
                    }
                }

                Node {
                    eulerRotation.y: 270
                    Model {
                        source: "#Rectangle"
                        position: Qt.vector3d(0, 0, root.sceneW / 2)
                        scale: Qt.vector3d(root.sceneW / 100, root.sceneH / 100, 1)
                        materials: PrincipledMaterial {
                            lighting: PrincipledMaterial.NoLighting
                            cullMode: Material.NoCulling
                            alphaMode: PrincipledMaterial.Blend
                            opacity: root.faceOpacity
                            baseColor: root.faceShade(3)
                            baseColorMap: Texture {
                                sourceItem: faceSlot3
                                generateMipmaps: true
                            }
                        }
                    }
                }
            }
        }
    }

    property real dragPitch: 0
    property real dragYaw: 0

    Behavior on dragPitch {
        enabled: !input.dragging
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }

    Behavior on dragYaw {
        enabled: !input.dragging
        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }

    function faceShade(faceIndex) {
        let rad = (hull.spin + root.dragYaw + faceIndex * 90) * Math.PI / 180;
        let v = 0.74 + 0.26 * Math.cos(rad);
        return Qt.rgba(v, v, v, 1);
    }

    readonly property real pitchTilt: 14 + dragPitch
    readonly property real alignment: {
        let a = (((hull.spin + root.dragYaw) % 90) + 90) % 90;
        return Math.min(a, 90 - a) / 45;
    }
    readonly property real faceOpacity: input.dragging ? 0.58 : (0.90 - 0.25 * alignment)
    readonly property real cameraDistance: 2200 + 750 * alignment

    MouseArea {
        id: input
        anchors.fill: parent
        focus: true
        enabled: CubeState.opened
        acceptedButtons: Qt.LeftButton

        property real pressX: 0
        property real pressY: 0
        property bool dragging: false

        onPressed: (mouse) => {
            pressX = mouse.x;
            pressY = mouse.y;
            dragging = false;
        }

        onPositionChanged: (mouse) => {
            if (!(mouse.buttons & Qt.LeftButton)) return;
            let dx = mouse.x - pressX;
            let dy = mouse.y - pressY;
            if (!dragging && (Math.abs(dx) > 6 || Math.abs(dy) > 6)) {
                dragging = true;
            }
            if (dragging) {
                root.dragYaw = dx * 0.35;
                root.dragPitch = Math.max(-55, Math.min(55, dy * 0.25));
            }
        }

        onReleased: {
            if (dragging) {
                let steps = -Math.round(root.dragYaw / 90);
                dragging = false;
                if (steps !== 0) CubeState.step(steps);
                root.dragYaw = 0;
                root.dragPitch = 0;
            } else {
                CubeState.commit();
                input.forceActiveFocus();
            }
        }

        onCanceled: {
            dragging = false;
            root.dragYaw = 0;
            root.dragPitch = 0;
        }

        onWheel: (wheel) => {
            CubeState.step(wheel.angleDelta.y > 0 ? 1 : -1);
        }

        Keys.onEscapePressed: CubeState.close()
        Keys.onLeftPressed: CubeState.step(-1)
        Keys.onRightPressed: CubeState.step(1)
        Keys.onUpPressed: CubeState.step(1)
        Keys.onDownPressed: CubeState.step(-1)
        Keys.onReturnPressed: CubeState.commit()
        Keys.onSpacePressed: CubeState.commit()

        Timer {
            id: focusRetry
            interval: 60
            repeat: false
            onTriggered: if (CubeState.opened) input.forceActiveFocus()
        }

        Connections {
            target: CubeState
            function onOpenedChanged() {
                if (CubeState.opened) {
                    input.forceActiveFocus();
                    focusRetry.restart();
                } else {
                    input.dragging = false;
                    root.dragYaw = 0;
                    root.dragPitch = 0;
                }
            }
        }
    }
}
