pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    property bool opened: false
    property var faces: []
    property int startIndex: 0
    property int frontIndex: 0
    property int stepCount: 0
    readonly property int faceCount: 4

    function finiteNum(value, lo, hi, fallback) {
        let n = Number(value);
        if (!isFinite(n)) return fallback;
        return Math.min(hi, Math.max(lo, n));
    }

    function boundText(value, max) {
        let s = String(value === undefined || value === null ? "" : value);
        return s.length > max ? s.slice(0, max) : s;
    }

    function workspaceById(id) {
        let values = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        for (let i = 0; i < values.length; i++) {
            if (values[i] && values[i].id === id) return values[i];
        }
        return null;
    }

    function windowsFor(workspace, monitor) {
        let out = [];
        if (!workspace || !monitor) return out;

        let toplevels = [];
        if (workspace.toplevels && workspace.toplevels.values && workspace.toplevels.values.length > 0) {
            toplevels = workspace.toplevels.values;
        } else if (Hyprland.toplevels && Hyprland.toplevels.values) {
            toplevels = Hyprland.toplevels.values.filter(t => t && t.workspace && t.workspace.id === workspace.id);
        }

        let monX = (monitor && typeof monitor.x === "number") ? monitor.x : 0;
        let monY = (monitor && typeof monitor.y === "number") ? monitor.y : 0;
        let monW = (monitor && typeof monitor.width === "number") ? monitor.width : 1920;
        let monH = (monitor && typeof monitor.height === "number") ? monitor.height : 1080;

        for (let i = 0; i < toplevels.length; i++) {
            let handle = toplevels[i];
            if (!handle) continue;

            let raw = handle.lastIpcObject || {};
            let at = Array.isArray(raw.at) && raw.at.length === 2 ? raw.at : [monX, monY];
            let size = Array.isArray(raw.size) && raw.size.length === 2 ? raw.size : [monW, monH];

            let width = finiteNum(size[0], 0, 32768, 0);
            let height = finiteNum(size[1], 0, 32768, 0);
            if (width <= 0 || height <= 0) continue;

            out.push({
                toplevel: handle.wayland || null,
                title: handle.title || raw.title || raw.class || "Window",
                x: finiteNum(at[0], -32768, 32768, 0) - monX,
                y: finiteNum(at[1], -32768, 32768, 0) - monY,
                width: width,
                height: height
            });

            if (out.length >= 64) break;
        }

        return out;
    }

    function rebuild() {
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();

        let focused = Hyprland.focusedWorkspace;
        if (!focused) {
            root.faces = [];
            return;
        }

        let base = Math.floor((focused.id - 1) / root.faceCount) * root.faceCount + 1;
        let built = [];

        for (let i = 0; i < root.faceCount; i++) {
            let id = base + i;
            let workspace = root.workspaceById(id);
            let monitor = (workspace && workspace.monitor) ? workspace.monitor : Hyprland.focusedMonitor;
            built.push({
                wsId: id,
                label: workspace && workspace.name && workspace.name !== String(id)
                    ? root.boundText(workspace.name, 64)
                    : "Workspace " + id,
                monitor: monitor,
                windows: workspace ? root.windowsFor(workspace, monitor) : []
            });
        }

        root.faces = built;
        root.startIndex = focused.id - base;
        root.frontIndex = root.startIndex;
        root.stepCount = 0;
    }

    function open() {
        root.rebuild();
        root.opened = true;
        rebuildDelay.restart();
    }

    function close() {
        root.opened = false;
    }

    function toggle() {
        if (root.opened) root.close();
        else root.open();
    }

    function step(dir) {
        if (!root.opened || root.faces.length === 0) return;
        root.stepCount += dir;
        root.frontIndex = ((root.startIndex + root.stepCount) % root.faceCount + root.faceCount) % root.faceCount;
    }

    function commit() {
        if (!root.opened) return;
        let face = root.faces[root.frontIndex];
        if (face && face.wsId > 0) {
            Hyprland.dispatch(`hl.dsp.focus({ workspace = "${face.wsId}" })`);
        }
        root.close();
    }

    GlobalShortcut {
        name: "cube"
        description: "Toggle Compiz cube"
        onPressed: root.toggle()
    }

    Timer {
        id: rebuildDelay
        interval: 200
        repeat: false
        onTriggered: if (root.opened) root.rebuild()
    }

    IpcHandler {
        target: "cube"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }

        function step(dir: int): void {
            root.step(dir);
        }

        function commit(): void {
            root.commit();
        }
    }
}
