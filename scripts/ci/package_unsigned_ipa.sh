#!/usr/bin/env bash
set -euo pipefail

APP="${1:?Usage: package_unsigned_ipa.sh path/to/App.app [output.ipa]}"
OUT="${2:-build/TonkeeperDev-unsigned.ipa}"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

# Unsigned sideload: embedded extensions are not co-signed and often crash on launch.
rm -rf "$APP/PlugIns" "$APP/Watch" "$APP/Extensions" 2>/dev/null || true

# KeeperCore is a dynamic SPM product; ensure it is inside the app before packaging.
PRODUCTS_DIR="$(cd "$(dirname "$APP")" && pwd)"
PKG_FW="$PRODUCTS_DIR/PackageFrameworks"
if [[ -d "$PKG_FW/KeeperCore.framework" && ! -d "$APP/Frameworks/KeeperCore.framework" ]]; then
  mkdir -p "$APP/Frameworks"
  cp -R "$PKG_FW/KeeperCore.framework" "$APP/Frameworks/"
  echo "Copied KeeperCore.framework into app bundle"
fi

mkdir -p "$STAGING/Payload"
cp -R "$APP" "$STAGING/Payload/$(basename "$APP")"

mkdir -p "$(dirname "$OUT")"
OUT_ABS="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"

(
  cd "$STAGING"
  zip -qr "$OUT_ABS" Payload
)

echo "Created unsigned IPA: $OUT_ABS ($(du -h "$OUT_ABS" | cut -f1))"
