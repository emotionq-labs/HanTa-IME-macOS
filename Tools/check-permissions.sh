#!/bin/bash
# Enforces the zero-permission rule (docs/PLAN.md 5.4).
#   Tools/check-permissions.sh             checks the source
#   Tools/check-permissions.sh HanTa.app   also checks a built app
set -euo pipefail
cd "$(dirname "$0")/.."

SYMBOLS='CGEvent|AXIsProcessTrusted|AXUIElement|IOHIDRequestAccess|IOHIDManager|URLSession|NSURLConnection|NWConnection|SMAppService|UNUserNotificationCenter'
FAILED=0
fail() { echo "error: $1" >&2; FAILED=1; }

SOURCES=()
for DIR in HanTa HanTaGlobal HanTaEngine/Sources; do [ -d "$DIR" ] && SOURCES+=("$DIR"); done
if grep -rnE "$SYMBOLS" --include='*.swift' "${SOURCES[@]}"; then fail "an API that needs a permission is used"; fi

# A usage description is the text of a permission dialog, so there must be none.
if grep -nE 'NS[A-Za-z]+UsageDescription' Config/*.plist; then fail "Info.plist can ask for a permission"; fi

# Everything an app may be entitled to. Anything else fails.
check_entitlements() {  # <name> <plist as JSON> <debug|release> <bundle ID>
  local PROBLEM
  PROBLEM=$(python3 -I -c '
import json, sys
entitlements, problems = json.loads(sys.argv[1]), []
if entitlements.pop("com.apple.security.app-sandbox", False) is not True: problems.append("App Sandbox is off")
# Without this, IMKServer cannot register its connection and no key arrives (PLAN 7.2). Only that one name is allowed.
names = entitlements.pop("com.apple.security.temporary-exception.mach-register.global-name", [])
if names != [sys.argv[3] + "_Connection"]: problems.append("mach-register must allow only the input method connection")
# Xcode adds this one to debug builds so that a debugger can attach.
if sys.argv[2] == "debug": entitlements.pop("com.apple.security.get-task-allow", None)
problems += ["not allowed: " + key for key in entitlements]
print("; ".join(problems))' "$2" "$3" "$4")
  [ -z "$PROBLEM" ] || fail "$1: $PROBLEM"
}
for FILE in Config/*.entitlements; do check_entitlements "$FILE" "$(plutil -convert json -o - "$FILE")" release '$(PRODUCT_BUNDLE_IDENTIFIER)'; done

if [ $# -gt 0 ]; then
  APP=$1
  BINARY="$APP/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$APP/Contents/Info.plist")"
  KIND=release
  [ "${CONFIGURATION:-Release}" = Debug ] && KIND=debug
  check_entitlements "$APP" "$(codesign -d --entitlements - --xml "$APP" 2>/dev/null | plutil -convert json -o - - 2>/dev/null || echo '{}')" "$KIND" "$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")"
  # The debug build keeps its code in a separate dylib next to the executable.
  for FILE in "$APP"/Contents/MacOS/*; do
    if nm -u "$FILE" 2>/dev/null | grep -E "$SYMBOLS"; then fail "$FILE links an API that needs a permission"; fi
    if otool -L "$FILE" | awk '/^\t/ {print $1}' | sort -u | grep -vE '^(/System/Library/|/usr/lib/|@rpath/HanTa[A-Za-z]*\.debug\.dylib)'; then
      fail "$FILE links a third-party library"
    fi
  done
  plutil -convert json -o - "$APP/Contents/Info.plist" | grep -qE 'UsageDescription' && fail "$APP can ask for a permission"
  [ -f "$BINARY" ] || fail "$BINARY is missing"
fi

[ "$FAILED" = 0 ] && echo "No permission is required."
exit "$FAILED"
