#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d /tmp/hyprcube-dev.XXXXXX)

cp "$repo"/qml/*.qml "$scratch"/
cp "$repo"/examples/shell.qml "$scratch"/

if [ -z "${NIXPKGS_QT6_QML_IMPORT_PATH:-}" ] && [ -d /nix/store ]; then
  q3d=$(ls -d /nix/store/*-qtquick3d-6.*/lib/qt-6/qml 2>/dev/null | head -1 || true)
  if [ -z "$q3d" ]; then
    echo "qtquick3d not found in /nix/store; set NIXPKGS_QT6_QML_IMPORT_PATH yourself" >&2
    exit 1
  fi
  export NIXPKGS_QT6_QML_IMPORT_PATH="$q3d"
fi

echo "config: $scratch"
exec timeout "${TIMEOUT:-10}" qs -p "$scratch"
