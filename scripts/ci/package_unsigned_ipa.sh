#!/usr/bin/env bash
set -euo pipefail

APP="${1:?Usage: package_unsigned_ipa.sh path/to/App.app [output.ipa]}"
OUT="${2:-build/TonkeeperDev-unsigned.ipa}"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

mkdir -p "$STAGING/Payload"
cp -R "$APP" "$STAGING/Payload/$(basename "$APP")"
mkdir -p "$(dirname "$OUT")"
(
  cd "$STAGING"
  zip -qr "$(cd - && pwd)/$OUT" Payload
)

echo "Created unsigned IPA: $OUT ($(du -h "$OUT" | cut -f1))"
