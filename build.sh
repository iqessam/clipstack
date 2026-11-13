#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP=ClipStack.app
mkdir -p build
FLAGS=(-O -swift-version 5 -target "$(uname -m)-apple-macosx13.0" -module-cache-path build/mc)

# Workaround for a known Command Line Tools bug: a duplicate bridging.modulemap
# causes "redefinition of module 'SwiftBridging'". Hide it via a VFS overlay.
CLT_SWIFT=/Library/Developer/CommandLineTools/usr/include/swift
if [[ "$(xcode-select -p)" == /Library/Developer/CommandLineTools && -f "$CLT_SWIFT/bridging.modulemap" ]]; then
  : > build/empty.modulemap
  cat > build/vfs.yaml <<YAML
{ "version": 0, "case-sensitive": "false", "roots": [
  { "type": "directory", "name": "$CLT_SWIFT",
    "contents": [ { "type": "file", "name": "bridging.modulemap", "external-contents": "$PWD/build/empty.modulemap" } ] } ] }
YAML
  FLAGS+=(-vfsoverlay build/vfs.yaml -Xcc -ivfsoverlay -Xcc build/vfs.yaml)
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc "${FLAGS[@]}" Sources/*.swift -o "$APP/Contents/MacOS/ClipStack"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"
