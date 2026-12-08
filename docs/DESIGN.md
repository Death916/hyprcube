# Design

Why the cube is built the way it is, and what it costs.

## Why not a compositor plugin

Hyprland renders in 2D and its plugin API has no supported hook for drawing transformed
workspace contents; plugins are also built against exact Hyprland headers, so every Hyprland
update is a rebuild. Compositors that do have a cube (KWin, Wayfire, GNOME Shell) implement it
inside their own render pipeline, which is not something a user-space shell can reach.

A Quickshell overlay gets the same result from public protocols only: layer-shell for the
surface, `hyprland-toplevel-export-v1` for window contents, and Hyprland IPC for workspace
switching. Nothing to rebuild when Hyprland changes.

## Data flow

1. `CubeState` (singleton, IPC target `cube`) reads `Hyprland.workspaces` and
   `Hyprland.toplevels`, and builds four face descriptors: workspace id, label, monitor and each
   window's rectangle relative to that monitor (from `lastIpcObject.at`/`.size`).
2. `CubeFace` renders one descriptor as an ordinary Qt Quick item: the face background, one
   `ScreencopyView` per window at its real position, a label. The front face's captures are
   `live`; the others are single frames taken when the cube opened.
3. `Cube` (a `PanelWindow` on the overflow layer) consumes those items as Qt Quick 3D textures
   (`Texture { sourceItem }`) and maps them onto four `#Rectangle` planes on a rotating `Node`.
   The camera pulls back while the hull is between faces so the corners stay inside the screen.
4. Committing dispatches `hl.dsp.focus({ workspace = "<id>" })` and fades the overlay out.

Four faces cover the workspaces `((focused - 1) / 4) * 4 + 1` to `+3`, matching Compiz's pager
row: spinning wraps inside the row, and crossing to another row is a normal workspace switch.

## Known Qt Quick 3D crash and its workaround

Toggling `visible` on the `PanelWindow` (unmapping and remapping the layer surface) aborts
Quickshell inside Qt Quick 3D 6.12:

```
stl_vector.h:1253: Assertion '__n < this->size()' failed
  std::vector<QMatrix4x4>::operator[]          libQt6Quick3DRuntimeRender
  calcGlobalNodeDataIndexedImpl
  QSSGGlobalRenderNodeData::updateGlobalState
  QSSGGlobalRenderNodeData::reindex
  QSSGRenderRoot::reindex
  QQuick3DSceneRenderer::synchronize
```

The crash is intermittent (an isolated instance survived several open/close cycles and died on
another run), and a variant that skipped rebuilding faces survived with the window still being
remapped, so remap is the strongest trigger rather than a proven sole cause.

The overlay therefore stays mapped for the life of the shell. When the cube is closed it is
transparent, its input region is an empty `Region`, its keyboard focus is `None`, and its 2D
texture sources and `View3D` are hidden. Only the contents toggle, never the surface.

## Performance notes

- A `ScreencopyView` with `live: true` captures a frame on every paint-node update, i.e. at
  compositor refresh rate, not when the application repaints. One full-screen live view is
  roughly `width * height * 4` bytes per frame (≈ 20 MB at 2880x1800, ≈ 2.5 GB/s at 120 Hz).
- Only the front face is live. Side faces are snapshots at open. Making all four live multiplies
  that traffic by four, which is fine for idle windows and ruinous for video playback.
- Face textures are capped at 1920 px wide (`texScale`) regardless of monitor resolution.

## Limits

- Faces are reconstructions: window rectangles, not the compositor's actual output. Hyprland
  borders, gaps, blur and rounding are approximated.
- Windows on workspaces that are not on screen can export stale or empty frames. Some
  applications are not exported at all (Firefox is the usual example) and fall back to a title
  card.
- The workspace switch happens when the spin settles, not during it.
- **A settled face fills the frame on its own.** Faces sit at exact 90° steps from the camera, so at
  rest (and after every spin) only the current face is visible — the cube shape, where two faces
  meet at an edge, exists only mid-spin. A Compiz-style cube keeps a constant yaw so three faces
  are always in view; matching that needs either a 45°-offset camera or a continuous scroll rather
  than the discrete step model used here. Known, and the next thing to address.
- Special workspaces (negative ids) are not handled; on multiple monitors every screen shows the
  focused monitor's row.

## Alternatives considered

- **Compositor-level cube** (KWin, Wayfire, GNOME): higher fidelity, but requires replacing
  Hyprland.
- **Hyprland plugin** (`hyprwm/hyprland-plugins#99` is the open request): true compositor
  rendering, but no supported 3D hook, header-pinned builds, and rebuilds on every update.
- **Hand-rolled projective matrices in plain Qt Quick** (the approach the two-face vertical
  switch in `hmayer/ancient-shell` uses): no Qt Quick 3D dependency and no crash class, but
  perspective textures warp unless the faces are subdivided, and there is no lighting, depth
  sorting or reflection to build on.
- **A native Qt Quick 3D plugin in Rust/C++**: only worth it for custom shading or rendering
  paths Qt Quick 3D does not expose; adds a compiled QML plugin to package and keep in sync.
