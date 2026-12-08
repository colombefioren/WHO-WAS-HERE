#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
editor="${GODOT:-godot}"
version=$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)
: "${version:?Missing project version}"
mkdir -p build dist
touch build/.gdignore dist/.gdignore
"$editor" --headless --editor --import
for platform in Linux Windows; do
    target="build/${platform,,}"
    mkdir -p "$target/licenses"
    if [[ "$platform" == Linux ]]; then
        executable="WHO WAS HERE.x86_64"
    else
        executable="WHO WAS HERE.exe"
    fi
    "$editor" --headless --export-release "$platform" "$target/$executable"
    cp assets/fonts/*-OFL.txt assets/fonts/*-Apache-2.0.txt licenses/*.txt "$target/licenses/"
    cp ASSET_LICENSES.md "$target/licenses/"
    cp docs/PLAY.txt "$target/"
    if [[ "$platform" == Linux ]]; then
        chmod +x "$target/$executable"
        cat > "$target/Compatibility.sh" <<'LAUNCH'
#!/bin/sh
cd "$(dirname "$0")" || exit 1
exec "./WHO WAS HERE.x86_64" --rendering-method gl_compatibility "$@"
LAUNCH
        chmod +x "$target/Compatibility.sh"
        archive_files=("$executable" "WHO WAS HERE.pck" Compatibility.sh PLAY.txt licenses)
    else
        printf '@echo off\r\ncd /d "%%~dp0"\r\n"WHO WAS HERE.exe" --rendering-method gl_compatibility %%*\r\n' > "$target/Compatibility.cmd"
        archive_files=("$executable" "WHO WAS HERE.pck" Compatibility.cmd PLAY.txt licenses)
    fi
    package="$(pwd)/dist/WHO-WAS-HERE-${platform,,}-x86_64-v$version.zip"
    # A fresh temporary archive prevents removed files from surviving an update.
    scratch="$(mktemp -d)"
    (cd "$target" && zip -q -r -6 "$scratch/game.zip" "${archive_files[@]}")
    mv "$scratch/game.zip" "$package"
    rmdir "$scratch"
    unzip -tq "$package"
done
