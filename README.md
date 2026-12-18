# hyprcube

A Compiz-style 3D desktop cube overlay for Hyprland, built with Quickshell and Qt Quick 3D.

![hyprcube](docs/media/cube.gif)

[Website](https://hyprcube.death916.xyz) · [1440p60 video](https://git.death916.xyz/death916/hyprcube/releases/download/v1.0.0/cube-1440p60.mp4)

## Requirements

- Hyprland (`hyprland-toplevel-export-v1` and `Quickshell.Hyprland`)
- Quickshell 0.3.x (`wlr-layer-shell`)
- Qt 6 `QtQuick3D` on Quickshell's QML import path

## Installation

### Nix / home-manager

```nix
{
  inputs.hyprcube.url = "git+https://git.death916.xyz/death916/hyprcube";

  imports = [ inputs.hyprcube.homeManagerModules.default ];

  programs.hyprcube.enable = true;
}
```

If home-manager session variables are not propagated to Quickshell, set `NIXPKGS_QT6_QML_IMPORT_PATH` in your compositor config and disable the module export with `programs.hyprcube.sessionVariable = false`.

### Manual (non-Nix)

Install Qt Quick 3D from your distro packages:

```sh
# Arch
sudo pacman -S qt6-quick3d

# Fedora
sudo dnf install qt6-qtquick3d

# Debian / Ubuntu
sudo apt install qml6-module-qtquick3d
```

Then copy the QML files into your Quickshell config directory:

```sh
cp qml/*.qml ~/.config/quickshell/
```

### Manual (Nix)

```sh
cp qml/*.qml ~/.config/quickshell/
export NIXPKGS_QT6_QML_IMPORT_PATH=$(nix-build --no-out-link '<nixpkgs>' -A qt6.qtquick3d)/lib/qt-6/qml
```

## Shell integration

Add `Cube` to your `shell.qml`:

```qml
Variants {
    model: Quickshell.screens
    delegate: Component {
        Cube {}
    }
}
```

Bind a key in `hyprland.lua`:

```lua
hl.bind("SUPER + O", hl.dsp.exec_cmd("qs ipc call cube toggle"))
```

## Controls

| Input | Action |
|---|---|
| Drag (left button) | Free-rotate cube (snaps to nearest face on release) |
| Wheel up / down | Spin next / previous face |
| Arrow keys | Spin next / previous face |
| Enter / Space / Left click | Switch to front face and close |
| Escape | Close without switching |
| IPC | `qs ipc call cube toggle\|open\|close\|step 1\|step -1\|commit` |

## Options

| Option | Default | Description |
|---|---|---|
| `programs.hyprcube.enable` | `false` | Install the QML files |
| `programs.hyprcube.targetDir` | `"quickshell"` | Target directory under `$XDG_CONFIG_HOME` |
| `programs.hyprcube.themeFile` | `null` | Custom `CubeTheme.qml` path |
| `programs.hyprcube.sessionVariable` | `true` | Export `NIXPKGS_QT6_QML_IMPORT_PATH` |

## License

MIT. See [LICENSE](LICENSE).
