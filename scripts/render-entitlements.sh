#!/usr/bin/env bash
#
# render-entitlements.sh — generate the entitlement plists that ldid applies
# after archiving.
#
# The checked-in ReleaseEntitlements.plist files hard-code
# `XYZ0123456.com.SideStore.SideStore`. ldid does not expand Xcode build
# variables, so any build that overrides DEVELOPMENT_TEAM / ORG_IDENTIFIER /
# BUNDLE_ID_SUFFIX produced entitlements that did not match the binary, which
# breaks the shared app group (and therefore widget + backup data sharing).
#
# Usage:
#   scripts/render-entitlements.sh <output-dir> <team-id> <bundle-id>
#
# Produces: app.plist, widget.plist, sidebackup.plist

set -euo pipefail

OUT_DIR="${1:?usage: render-entitlements.sh <output-dir> <team-id> <bundle-id>}"
TEAM_ID="${2:?missing team id}"
BUNDLE_ID="${3:?missing bundle id}"

APP_GROUP="group.${BUNDLE_ID}"

mkdir -p "${OUT_DIR}"

cat > "${OUT_DIR}/app.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>application-identifier</key>
	<string>${TEAM_ID}.${BUNDLE_ID}</string>
	<key>aps-environment</key>
	<string>development</string>
	<key>com.apple.developer.siri</key>
	<true/>
	<key>com.apple.developer.team-identifier</key>
	<string>${TEAM_ID}</string>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>${APP_GROUP}</string>
	</array>
	<key>get-task-allow</key>
	<true/>
</dict>
</plist>
PLIST

cat > "${OUT_DIR}/widget.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>application-identifier</key>
	<string>${TEAM_ID}.${BUNDLE_ID}.AltWidget</string>
	<key>com.apple.developer.team-identifier</key>
	<string>${TEAM_ID}</string>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>${APP_GROUP}</string>
	</array>
	<key>get-task-allow</key>
	<true/>
</dict>
</plist>
PLIST

cat > "${OUT_DIR}/sidebackup.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>${APP_GROUP}</string>
	</array>
</dict>
</plist>
PLIST

printf '  [entitlements] rendered for %s.%s (group %s)\n' "${TEAM_ID}" "${BUNDLE_ID}" "${APP_GROUP}"
