#!/bin/sh
set -eu
cd "$(dirname "$0")"
out=$(mktemp -d "${TMPDIR:-/tmp}/LessSizeBuild.XXXXXXXX")
app="$out/LessSizeMenu.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Icons.xcassets/*.imageset/*.png "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
swiftc -swift-version 5 -warnings-as-errors -O -module-cache-path "$out/modules" \
    Status.swift Reader.swift Session.swift main.swift -o "$app/Contents/MacOS/LessSizeMenu"
printf '%s\n' "$app"
