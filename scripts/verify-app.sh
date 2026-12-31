#!/usr/bin/env bash
# Verify the built app bundle: universal binary, macOS 14.0 deployment target,
# menu bar accessory flags, valid icon, and a valid ad-hoc signature.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="${1:-$ROOT/dist/CountdownAssistant.app}"
if [[ "$APP" != /* ]]; then
  APP="$ROOT/$APP"
fi

EXECUTABLE="$APP/Contents/MacOS/CountdownAssistant"
PLIST="$APP/Contents/Info.plist"
ICON="$APP/Contents/Resources/AppIcon.icns"

fail() {
  echo "error: $*" >&2
  exit 1
}

[[ -d "$APP" ]] || fail "app bundle not found at $APP"
[[ -x "$EXECUTABLE" ]] || fail "executable missing or not executable: $EXECUTABLE"
[[ -f "$PLIST" ]] || fail "Info.plist missing"
[[ -f "$ICON" ]] || fail "AppIcon.icns missing"

echo "==> Binary architectures"
ARCHS="$(lipo -archs "$EXECUTABLE")"
echo "$ARCHS"
[[ "$ARCHS" == *"arm64"* ]] || fail "arm64 slice missing"
[[ "$ARCHS" == *"x86_64"* ]] || fail "x86_64 slice missing"

echo "==> Bundle metadata"
plutil -lint "$PLIST"
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST")"
BUNDLE_EXECUTABLE="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$PLIST")"
MIN_OS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$PLIST")"
IS_AGENT="$(/usr/libexec/PlistBuddy -c 'Print :LSUIElement' "$PLIST")"
echo "CFBundleIdentifier=$BUNDLE_ID"
echo "CFBundleExecutable=$BUNDLE_EXECUTABLE"
echo "LSMinimumSystemVersion=$MIN_OS"
echo "LSUIElement=$IS_AGENT"
[[ "$BUNDLE_EXECUTABLE" == "CountdownAssistant" ]] || fail "unexpected CFBundleExecutable"
[[ "$MIN_OS" == "14.0" ]] || fail "LSMinimumSystemVersion should be 14.0, got $MIN_OS"
[[ "$IS_AGENT" == "true" ]] || fail "LSUIElement must be true for a menu bar accessory app"

echo "==> Deployment target in Mach-O load commands"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
otool -l "$EXECUTABLE" > "$TMP_DIR/otool.txt"
echo "minos entries:"
grep -E 'minos ' "$TMP_DIR/otool.txt" | sort | uniq -c
MINOS_COUNT="$(grep -cE 'minos 14\.0[[:space:]]*$' "$TMP_DIR/otool.txt" || true)"
[[ "$MINOS_COUNT" -ge 2 ]] || fail "expected both architecture slices to target macOS 14.0 (found $MINOS_COUNT entries)"

echo "==> Icon validity"
iconutil -c iconset "$ICON" -o "$TMP_DIR/AppIcon.iconset"
echo "iconutil decoded AppIcon.icns successfully"

echo "==> Code signature"
codesign --verify --strict --verbose=2 "$APP"

echo "==> Bundle verification passed"
