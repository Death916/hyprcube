# hyprcube

A Compiz-style desktop cube for Hyprland, drawn as a Quickshell overlay with Qt Quick 3D.

Press a key, the current screen zooms back into a four-faced cube of your workspace "row",
spin it with the wheel or arrow keys, and the face you commit to becomes the active
workspace. Compiz's `desktop cube` / `rotate cube`, rebuilt on Wayland without a compositor
plugin.

- Four faces per row, Compiz semantics: workspaces 1-4, 5-8, and so on.
- Faces are composed from live per-window captures (`hyprland-toplevel-export-v1`) over the
  workspace background. The face you are looking at updates live; the others are snapshots
  taken when the cube opened.
- Any compositor/window setup Hyprland can export works; windows Hyprland refuses to export
  fall back to a title card.
- Plain QML, no compositor plugin, no Hyprland ABI coupling: survives Hyprland updates.

Status: v1, works. Tested with Hyprland 0.57.0, Quickshell 0.3.2 and Qt 6.12 on an AMD
RDNA 3.5 iGPU. `docs/DESIGN.md` covers the architecture, the Qt Quick 3D crash workaround and
the performance numbers.

Known limitation: faces sit at exact 90° steps, so at rest one face fills the frame and the cube
corner only appears mid-spin. A constant camera yaw (Compiz keeps three faces in view) is the next
change — see "Limits" in `docs/DESIGN.md`.

![hyprcube: four faces spinning](docs/media/cube.gif)

[1440p60 video (6.9 s, 4.4 MB)](https://git.death916.xyz/death916/hyprcube/releases/download/v1.0.0/cube-1440p60.mp4)

## Requirements

- Hyprland with `hyprland-toplevel-export-v1` (current releases have it) and
  `Quickshell.Hyprland` support.
- Quickshell 0.3.x with `wlr-layer-shell`.
- Qt 6.12 `QtQuick3D` reachable from Quickshell's QML import path. Quickshell does not ship
  it; see Installation. Without it, `import QtQuick3D` fails and the cube never appears.
- A shell that instantiates the cube (one `Variants` block, see below).

## Installation

### Nix / home-manager

```nix
{
  inputs.hyprcube.url = "git+https://git.death916.xyz/death916/hyprcube";

  # in your home-manager module
  imports = [ inputs.hyprcube.homeManagerModules.default ];

  programs.hyprcube.enable = true;
}
```

The module installs `Cube.qml`, `CubeFace.qml`, `CubeState.qml` and `CubeTheme.qml` into
`~/.config/quickshell` (override with `programs.hyprcube.targetDir`) and sets
`NIXPKGS_QT6_QML_IMPORT_PATH` to the QtQuick3D QML directory. The quickshell wrapper
prepends its own paths to that variable and keeps inherited values, so this composes with
the package's environment.

If your session does not propagate home-manager session variables to Quickshell (for
example a compositor started outside the systemd user session), set the variable in the
compositor environment instead:

```
env = NIXPKGS_QT6_QML_IMPORT_PATH,/nix/store/...-qtquick3d-6.x.y/lib/qt-6/qml
```

`programs.hyprcube.sessionVariable = false` turns the module's own export off.

### Manual

```sh
cp qml/*.qml ~/.config/quickshell/
export NIXPKGS_QT6_QML_IMPORT_PATH=$(nix-build --no-out-link '<nixpkgs>' -A qt6.qtquick3d)/lib/qt-6/qml
```

(QtQuick3D's QML modules live in `<qtquick3d>/lib/qt-6/qml`. Its plugin resolves its own
libraries through its RUNPATH, so no `LD_LIBRARY_PATH` is needed.)

## Shell integration

Quickshell only creates types for the config directory it runs, so the host shell has to
instantiate the cube. Add to your `shell.qml`:

```qml
Variants {
    model: Quickshell.screens
    delegate: Component {
        Cube {}
    }
}
```

Then bind a key to the IPC target (Hyprland examples):

```
# hyprland.conf
bind = SUPER, O, exec, qs ipc call cube toggle
```

```lua
-- hyprland.lua
hl.bind("SUPER + O", hl.dsp.exec_cmd("qs ipc call cube toggle"))
```

The cube also registers a Quickshell `GlobalShortcut` named `cube`, if your shell forwards
those.

## Controls

| Input | Action |
|---|---|
| wheel up / down | spin one face forward / back |
| Left / Right / Up / Down | same as wheel (needs keyboard focus on the overlay) |
| Enter / Space / left click | commit the front face and close |
| Escape | close without switching |
| IPC | `qs ipc call cube toggle\|open\|close\|step 1\|step -1\|commit` |

Click commits rather than rotating: there is no drag-to-spin yet. `step` is the reliable way
to rotate from a keybind, because it does not depend on the layer surface receiving
keyboard focus.

## Options

| Option | Default | Meaning |
|---|---|---|
| `programs.hyprcube.enable` | `false` | install the QML files |
| `programs.hyprcube.targetDir` | `"quickshell"` | directory under `$XDG_CONFIG_HOME` |
| `programs.hyprcube.themeFile` | `null` | path to a `CubeTheme.qml` replacing the bundled theme |
| `programs.hyprcube.sessionVariable` | `true` | export `NIXPKGS_QT6_QML_IMPORT_PATH` |

`CubeTheme.qml` is a `pragma Singleton` with `bg`, `bgSubtle`, `fg`, `fgSubtle`,
`fontFamily`, `fontSizeLarge` and `radius`. Edit the copy, or point `themeFile` at a
generated one to follow the host shell's palette.

## How it works

1. `CubeState` reads `Hyprland.workspaces`/`toplevels` and builds four face descriptors:
   workspace id, label, monitor, and each window's rectangle relative to the monitor.
2. `CubeFace` renders one face as a plain Qt Quick item: background, one `ScreencopyView`
   per window at its real geometry, plus a label. The front face's captures are `live`,
   the others are single frames.
3. `Cube` (a `PanelWindow` on the overflow layer) feeds each face item into a Qt Quick 3D
   `Texture { sourceItem }`, mapped onto four `#Rectangle` planes on a rotating `Node`.
   The camera backs off while the hull is between faces so the corners fit the screen.
4. Committing dispatches `hl.dsp.focus({ workspace = "N" })` and fades the overlay out.

The overlay window stays mapped for the lifetime of the shell: when the cube is closed it is
transparent, its input region is empty and its 3D content is hidden. Toggling `visible` on the
`PanelWindow` (unmapping/remapping the layer surface) was the most reliable way to hit a QtQuick3D
6.12 abort — a glibcxx assert inside `QSSGGlobalRenderNodeData::reindex` during the next scene sync —
so visibility is toggled inside the window instead of on the window.

## Known limits

- The faces are reconstructions, not a compositor render: Hyprland's borders, gaps, blur and
  rounding are approximated by window rectangles.
- Windows on workspaces that are not on screen can export stale or empty frames; some apps
  (Firefox is the usual example) are not exported at all and show a title card.
- The workspace switch happens when the spin settles, not during it.
- Only the four workspaces of the focused workspace's row are reachable from inside the cube;
  crossing rows needs a normal workspace switch.
- Special workspaces (negative ids) are not handled.
- On multiple monitors every screen's cube shows the focused monitor's row.
- Live captures cost a full-window copy per rendered frame while the cube is open, per live
  view. Only the front face is live by design.
- The always-mapped overlay is a workaround for a QtQuick3D 6.12 crash on surface remap; see
  "How it works".

## Prior art

Compiz's `desktop cube`/`rotate cube` is the original. On Wayland, the cube exists inside
compositors (KWin's Cube effect and its `Prism` fork, Wayfire's `cube` plugin, GNOME's
Desktop Cube extension). For Hyprland, `samine825/Hypr3D` renders windows in 3D from a
plugin, and `hmayer/ancient-shell` ships a two-face vertical cube as a Quickshell
switch animation. This project differs in being an on-demand, interactively rotated
four-face cube built with Qt Quick 3D inside Quickshell, with no compositor plugin.

## License

MIT. See `LICENSE`.
