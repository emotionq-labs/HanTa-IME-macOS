#!/bin/bash
# Builds the installer package (docs/RELEASE.md 3).
#   Tools/build-pkg.sh             unsigned, to test the package on this Mac; never publish it
#   Tools/build-pkg.sh --release   signed, notarized and stapled
# --release needs both Developer ID certificates in the keychain and a notarytool profile (HANTA_NOTARY_PROFILE,
# default HanTa-Notary). Set HANTA_TEAM_ID if the keychain holds certificates of more than one team.
set -euo pipefail
cd "$(dirname "$0")/.."

die() { echo "error: $1" >&2; exit 1; }
RELEASE=NO
case "${1:-}" in
  '') ;;
  --release) RELEASE=YES ;;
  *) die "unknown option $1" ;;
esac

VERSION=$(sed -n 's/^MARKETING_VERSION = //p' Config/HanTa.xcconfig)
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || die "no version in Config/HanTa.xcconfig"
OUT=build/pkg
APP_PATH="Library/Input Methods/HanTa.app"
SIGNING=()

if [ "$RELEASE" = YES ]; then
  # Fail before the long build, not after it.
  [ -z "$(git status --porcelain)" ] || die "commit or remove local changes first"
  identity() {  # <kind>: prints the one matching certificate name
    local FOUND
    FOUND=$(security find-identity -v | sed -n "s/.*\"\(Developer ID $1: .*(${HANTA_TEAM_ID:-[A-Z0-9]*})\)\"/\1/p" | sort -u)
    [ -n "$FOUND" ] || die "no Developer ID $1 certificate in the keychain"
    [ "$(wc -l <<<"$FOUND")" -eq 1 ] || die "several Developer ID $1 certificates: set HANTA_TEAM_ID"
    echo "$FOUND"
  }
  APPLICATION=$(identity Application)
  INSTALLER=$(identity Installer)
  PROFILE=${HANTA_NOTARY_PROFILE:-HanTa-Notary}
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null || die "the notarytool profile $PROFILE does not work"
  TEAM=${APPLICATION##*\(}
  SIGNING=("CODE_SIGN_IDENTITY=$APPLICATION" "DEVELOPMENT_TEAM=${TEAM%)}" "OTHER_CODE_SIGN_FLAGS=--timestamp")
fi

rm -rf "$OUT"
mkdir -p "$OUT/payload/$(dirname "$APP_PATH")"

echo "== Building HanTa $VERSION"
xcodebuild -project HanTa.xcodeproj -scheme HanTa -configuration Release -derivedDataPath build \
  -archivePath "$OUT/HanTa.xcarchive" -destination 'generic/platform=macOS' \
  ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO HANTA_DEPLOY=NO ${SIGNING[@]+"${SIGNING[@]}"} archive -quiet
BUILT=$(find "$OUT/HanTa.xcarchive/Products" -name HanTa.app -type d -prune)
[ -d "$BUILT" ] || die "the archive holds no HanTa.app"
APP="$OUT/payload/$APP_PATH"
ditto "$BUILT" "$APP"

echo "== Checking the app"
codesign --verify --strict --deep "$APP"
[ "$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")" = "$VERSION" ] || die "wrong version in the app"
lipo "$APP/Contents/MacOS/HanTa" -verify_arch arm64 x86_64 || die "the app is not universal"
for FILE in LICENSE-MIT LICENSE-APACHE NOTICE hanja_dict.db; do [ -s "$APP/Contents/Resources/$FILE" ] || die "$FILE is missing from the app"; done
Tools/check-permissions.sh "$APP"

echo "== Packaging"
# The distribution moves "/" to the home folder of whoever installs, so no home path may be written here.
pkgbuild --root "$OUT/payload" --component-plist Packaging/component.plist --install-location / \
  --identifier io.github.emotionq.inputmethod.HanTa --version "$VERSION" --scripts Packaging/scripts \
  --quiet "$OUT/HanTa-component.pkg"
sed "s/@VERSION@/$VERSION/" Packaging/Distribution.xml > "$OUT/Distribution.xml"
UNSIGNED="$OUT/HanTa-$VERSION-unsigned.pkg"
productbuild --distribution "$OUT/Distribution.xml" --resources Packaging/resources --package-path "$OUT" --quiet "$UNSIGNED"

if [ "$RELEASE" = NO ]; then
  echo "Built $UNSIGNED (unsigned: for testing on this Mac only)"
  exit 0
fi

PKG="$OUT/HanTa-$VERSION.pkg"
echo "== Signing and notarizing"
productsign --timestamp --sign "$INSTALLER" "$UNSIGNED" "$PKG"
rm "$UNSIGNED"
# notarytool can exit with 0 although Apple rejected the package, so read the status.
RESULT=$(xcrun notarytool submit "$PKG" --keychain-profile "$PROFILE" --wait --output-format json)
if [ "$(plutil -extract status raw - <<<"$RESULT")" != Accepted ]; then
  xcrun notarytool log "$(plutil -extract id raw - <<<"$RESULT")" --keychain-profile "$PROFILE" >&2 || true
  die "notarization failed"
fi
xcrun stapler staple "$PKG"
xcrun stapler validate "$PKG"
spctl --assess --type install -vv "$PKG"
(cd "$OUT" && shasum -a 256 "HanTa-$VERSION.pkg" > "HanTa-$VERSION.pkg.sha256")
echo "Built $PKG"
echo "Now do the manual checks in docs/RELEASE.md before publishing."
