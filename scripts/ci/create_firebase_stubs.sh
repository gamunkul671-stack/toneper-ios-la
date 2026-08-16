#!/bin/bash
# Minimal GoogleService-Info.plist stubs for CI (real files live in private ios_keys repo).
set -euo pipefail

ROOT="${1:-Tonkeeper/Resources/Firebase}"

write_plist() {
  local folder="$1"
  local bundle_id="$2"
  local dir="${ROOT}/${folder}"
  mkdir -p "$dir"
  cat > "${dir}/GoogleService-Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>API_KEY</key>
	<string>AIzaSyCiStubKeyForGitHubActionsOnly</string>
	<key>GCM_SENDER_ID</key>
	<string>123456789012</string>
	<key>PLIST_VERSION</key>
	<string>1</string>
	<key>BUNDLE_ID</key>
	<string>${bundle_id}</string>
	<key>PROJECT_ID</key>
	<string>tonkeeper-ci-stub</string>
	<key>STORAGE_BUCKET</key>
	<string>tonkeeper-ci-stub.appspot.com</string>
	<key>IS_ADS_ENABLED</key>
	<false/>
	<key>IS_ANALYTICS_ENABLED</key>
	<false/>
	<key>IS_APPINVITE_ENABLED</key>
	<false/>
	<key>IS_GCM_ENABLED</key>
	<false/>
	<key>IS_SIGNIN_ENABLED</key>
	<false/>
	<key>GOOGLE_APP_ID</key>
	<string>1:123456789012:ios:ci000000000000000000</string>
</dict>
</plist>
EOF
  echo "Created ${dir}/GoogleService-Info.plist"
}

write_plist Tonkeeper com.jbig.tonkeeper
write_plist TonkeeperDev com.jbig.tonkeeper.dev
write_plist TonkeeperUK com.jbig.tonkeeperUK
write_plist TonkeeperXDebug com.jbig.tonkeeper.debug
write_plist TonkeeperXRelease com.jbig.tonkeeper
