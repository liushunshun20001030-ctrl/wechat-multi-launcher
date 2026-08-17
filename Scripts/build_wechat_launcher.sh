#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/Sources/WeChatMultiLauncher.swift"
APP="$ROOT/outputs/微信多开启动器.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc "$SRC" \
  -framework Cocoa \
  -o "$APP/Contents/MacOS/WeChatMultiLauncher"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDisplayName</key>
	<string>微信多开启动器</string>
	<key>CFBundleExecutable</key>
	<string>WeChatMultiLauncher</string>
	<key>CFBundleIdentifier</key>
	<string>local.codex.wechat-multi-launcher</string>
	<key>CFBundleName</key>
	<string>WeChatMultiLauncher</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>0.1.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
</dict>
</plist>
PLIST

chmod +x "$APP/Contents/MacOS/WeChatMultiLauncher"
echo "$APP"
