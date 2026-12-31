#!/usr/bin/env bash
# Build a universal (arm64 + x86_64) menu bar app bundle with a macOS 14 deployment target.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

APP_NAME="CountdownAssistant"
DIST_DIR="$ROOT/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: building the macOS app bundle requires macOS with Xcode or the Swift toolchain." >&2
  exit 1
fi

echo "==> Building $APP_NAME (release, universal arm64 + x86_64, deployment target $MACOSX_DEPLOYMENT_TARGET)"
swift build -c release --arch arm64 --arch x86_64

BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path 2>/dev/null | tail -n 1 || true)"
if [[ -z "$BIN_DIR" || ! -f "$BIN_DIR/$APP_NAME" ]]; then
  BIN_DIR="$ROOT/.build/apple/Products/Release"
fi
BINARY="$BIN_DIR/$APP_NAME"
if [[ ! -f "$BINARY" ]]; then
  echo "error: built binary not found at $BINARY" >&2
  exit 1
fi

echo "==> Packaging $APP_NAME.app"
plutil -lint "$ROOT/Resources/Info.plist"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BINARY" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP_DIR/Contents/PkgInfo"
chmod +x "$APP_DIR/Contents/MacOS/$APP_NAME"

echo "==> Signing ad-hoc (no Developer ID, not notarized)"
codesign --force --sign - --timestamp=none "$APP_DIR"
codesign --verify --strict --verbose=2 "$APP_DIR"

echo "==> Built $APP_DIR"
