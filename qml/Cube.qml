import QtQuick
import QtQuick3D
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: CubeState.opened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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

    readonly property var monitor: screen
    readonly property real monitorWidth: monitor && monitor.width > 0 ? monitor.width : 1920
    readonly property real monitorHeight: monitor && monitor.height > 0 ? monitor.height : 1080
    readonly property real texScale: Math.min(1, 1920 / Math.max(1, monitorWidth))
    readonly property real faceW: Math.max(1, Math.round(monitorWidth * texScale))
    readonly property real faceH: Math.max(1, Math.round(monitorHeight * texScale))

    readonly property real sceneW: 1300
    readonly property real sceneH: sceneW * faceH / faceW

    Item {
        id: sourceHost
        width: root.faceW
        height: root.faceH
        visible: CubeState.opened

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

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: CubeTheme.bg
        opacity: CubeState.opened ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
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

                eulerRotation.y: spin + root.yawOffset

                Behavior on spin {
                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                }

                Model {
                    source: "#Rectangle"
                    position: Qt.vector3d(0, root.sceneH / 2, 0)
                    eulerRotation.x: -90
                    scale: Qt.vector3d(root.sceneW / 100, root.sceneW / 100, 1)
                    materials: PrincipledMaterial {
                        lighting: PrincipledMaterial.NoLighting
                        baseColor: CubeTheme.bgSubtle
                    }
                }

                Model {
                    source: "#Rectangle"
                    position: Qt.vector3d(0, -root.sceneH / 2, 0)
                    eulerRotation.x: 90
                    scale: Qt.vector3d(root.sceneW / 100, root.sceneW / 100, 1)
                    materials: PrincipledMaterial {
                        lighting: PrincipledMaterial.NoLighting
                        baseColor: CubeTheme.bgSubtle
                    }
                }

                Node {
                    eulerRotation.y: 0
                    Model {
                        source: "#Rectangle"
                        position: Qt.vector3d(0, 0, root.sceneW / 2)
                        scale: Qt.vector3d(root.sceneW / 100, root.sceneH / 100, 1)
                        materials: PrincipledMaterial {
                            lighting: PrincipledMaterial.NoLighting
                            cullMode: Material.BackFaceCulling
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
                            cullMode: Material.BackFaceCulling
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
                            cullMode: Material.BackFaceCulling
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
                            cullMode: Material.BackFaceCulling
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

    readonly property real pitchTilt: 14
    readonly property real yawOffset: -26
    readonly property real alignment: {
        let a = (((hull.spin + yawOffset) % 90) + 90) % 90;
        return Math.min(a, 90 - a) / 45;
    }
    readonly property real cameraDistance: 2250 + 650 * alignment

    MouseArea {
        id: input
        anchors.fill: parent
        focus: true
        enabled: CubeState.opened
        acceptedButtons: Qt.LeftButton

        onClicked: {
            CubeState.commit();
            input.forceActiveFocus();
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

        Connections {
            target: CubeState
            function onOpenedChanged() {
                if (CubeState.opened) input.forceActiveFocus();
            }
        }
    }
}
