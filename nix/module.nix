{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.hyprcube;
  qmlDir = ../qml;
in
{
  options.programs.hyprcube = {
    enable = lib.mkEnableOption "Compiz-style desktop cube overlay for Quickshell";

    targetDir = lib.mkOption {
      type = lib.types.str;
      default = "quickshell";
      description = "Directory under $XDG_CONFIG_HOME that receives the cube QML files.";
    };

    themeFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = ../qml/CubeTheme.qml;
      description = ''
        CubeTheme.qml to install instead of the bundled neutral theme. Use this to match
        the host shell's palette.
      '';
    };

    sessionVariable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Set NIXPKGS_QT6_QML_IMPORT_PATH so quickshell can import QtQuick3D. Disable if the
        environment already provides that path (for example from the compositor config).
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile."${cfg.targetDir}/Cube.qml".source = qmlDir + "/Cube.qml";
    xdg.configFile."${cfg.targetDir}/CubeFace.qml".source = qmlDir + "/CubeFace.qml";
    xdg.configFile."${cfg.targetDir}/CubeState.qml".source = qmlDir + "/CubeState.qml";
    xdg.configFile."${cfg.targetDir}/CubeTheme.qml".source =
      if cfg.themeFile != null then cfg.themeFile else qmlDir + "/CubeTheme.qml";

    home.sessionVariables = lib.mkIf cfg.sessionVariable {
      NIXPKGS_QT6_QML_IMPORT_PATH = lib.mkDefault "${pkgs.qt6.qtquick3d}/lib/qt-6/qml";
    };
  };
}
