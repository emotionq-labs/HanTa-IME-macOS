#!/bin/bash
# Installs a debug build for the current user. Runs as a post-build action of the HanTa scheme, after code signing.
set -euo pipefail

[ "${HANTA_DEPLOY:-NO}" = YES ] && [ "${CONFIGURATION:-}" = Debug ] && [ -z "${CI:-}" ] || exit 0

APP="$TARGET_BUILD_DIR/$FULL_PRODUCT_NAME"
DESTINATION="$HOME/Library/Input Methods/$FULL_PRODUCT_NAME"
codesign --verify --strict "$APP"

mkdir -p "$(dirname "$DESTINATION")"
rm -rf "$DESTINATION"
ditto "$APP" "$DESTINATION"
# macOS starts the new build on the next key press.
killall "$EXECUTABLE_NAME" 2>/dev/null || true
echo "Installed $DESTINATION"
