#!/usr/bin/env bash
# Installs Godot and only the two Windows templates this game needs.
set -euo pipefail

base="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION"
package="Godot_v${GODOT_VERSION}_${GODOT_PLATFORM:-linux.x86_64}"
templates="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 3 -o "$work/godot.zip" "$base/$package.zip"
curl -fsSL --retry 3 -o "$work/templates.tpz" "$base/Godot_v${GODOT_VERSION}_export_templates.tpz"
echo "$GODOT_SHA256  $work/godot.zip" | sha256sum --check
echo "$TEMPLATES_SHA256  $work/templates.tpz" | sha256sum --check

mkdir -p "$HOME/godot" "$templates"
unzip -q "$work/godot.zip" -d "$work"
install -m 755 "$work/$package" "$HOME/godot/godot"
unzip -q -j -o "$work/templates.tpz" \
  templates/windows_release_x86_64.exe templates/windows_release_arm64.exe -d "$templates"
"$HOME/godot/godot" --version