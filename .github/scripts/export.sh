#!/usr/bin/env bash
# Exports the game for both processors into build/x64 and build/ARM64.
set -euo pipefail

rm -rf build
for arch in x64 ARM64; do
  out="build/$arch"
  mkdir -p "$out"
  "$HOME/godot/godot" --headless --export-release "Windows $arch" "$out/Oborozuki Battle.exe" 2>&1 | tee "build/$arch.log"
  if grep -qE 'SCRIPT ERROR|^ERROR' "build/$arch.log"; then
    echo "Export for $arch reported errors." >&2
    exit 1
  fi
  test -s "$out/Oborozuki Battle.pck"
  # Offset 0x3c points to the PE header; the processor type follows its signature.
  header=$(od -An -tu4 -j60 -N4 "$out/Oborozuki Battle.exe" | tr -d ' ')
  machine=$(od -An -tx2 -j$((header + 4)) -N2 "$out/Oborozuki Battle.exe" | tr -d ' ')
  case "$arch" in x64) want=8664 ;; ARM64) want=aa64 ;; esac
  if [ "$machine" != "$want" ]; then
    echo "Expected a $arch program ($want) but got $machine." >&2
    exit 1
  fi
  cp README.txt "$out/README.txt"
  cp ui/OFL.txt "$out/Kanit-OFL.txt"
done
ls -l build/x64 build/ARM64