#!/usr/bin/env bash
#
# verify-ipa.sh — structural validation of the packaged Dls-loader.ipa.
#
# Catches the failure modes that a plain `zip` + upload would hide:
#   * missing helper IPA (SideBackup) or widget extension
#   * missing executable / wrong architecture
#   * unresolved build variables in Info.plist
#   * entitlements that do not match the bundle identifier
#   * leftover code signature or provisioning profile in a fakesigned build
#
# Usage: scripts/verify-ipa.sh <path-to-ipa> [expected-bundle-id]

set -uo pipefail

IPA="${1:?usage: verify-ipa.sh <path-to-ipa> [expected-bundle-id]}"
EXPECTED_BUNDLE_ID="${2:-}"

FAILURES=0
CHECKS=0

pass() { CHECKS=$((CHECKS + 1)); printf '  \033[32mPASS\033[0m  %s\n' "$*"; }
fail() { CHECKS=$((CHECKS + 1)); FAILURES=$((FAILURES + 1)); printf '  \033[31mFAIL\033[0m  %s\n' "$*"; }
info() { printf '  ----  %s\n' "$*"; }

plist_value() {
  local file="$1" key="$2"
  if command -v plutil >/dev/null 2>&1; then
    plutil -extract "${key}" raw -o - "${file}" 2>/dev/null
  else
    python3 - "${file}" "${key}" <<'PY' 2>/dev/null
import plistlib, sys
with open(sys.argv[1], 'rb') as fh:
    data = plistlib.load(fh)
print(data.get(sys.argv[2], ''))
PY
  fi
}

[[ -f "${IPA}" ]] || { echo "IPA not found: ${IPA}" >&2; exit 1; }

WORK_DIR="$(mktemp -d)"
cleanup() { rm -rf "${WORK_DIR}"; }
trap cleanup EXIT

info "inspecting ${IPA} ($(du -h "${IPA}" | cut -f1))"
unzip -q "${IPA}" -d "${WORK_DIR}" || { echo "IPA is not a readable zip archive" >&2; exit 1; }

APP_DIRS=("${WORK_DIR}"/Payload/*.app)
if [[ ${#APP_DIRS[@]} -ne 1 || ! -d "${APP_DIRS[0]}" ]]; then
  echo "Expected exactly one Payload/*.app, found ${#APP_DIRS[@]}" >&2
  exit 1
fi
APP="${APP_DIRS[0]}"
APP_NAME="$(basename "${APP}" .app)"

# --- bundle layout -----------------------------------------------------------
[[ -f "${APP}/Info.plist" ]] && pass "Info.plist present" || fail "Info.plist missing"
[[ -f "${APP}/DLS.conf" ]] && pass "DLS.conf bundled" || fail "DLS.conf missing from bundle"
[[ -f "${APP}/PrivacyInfo.xcprivacy" ]] && pass "PrivacyInfo.xcprivacy bundled" || fail "PrivacyInfo.xcprivacy missing"
[[ -f "${APP}/SideBackup.ipa" ]] && pass "SideBackup.ipa helper bundled" || fail "SideBackup.ipa missing (backup feature would fail at runtime)"

WIDGET_EXEC="${APP}/PlugIns/AltWidgetExtension.appex/AltWidgetExtension"
[[ -f "${WIDGET_EXEC}" ]] && pass "widget extension executable present" || fail "widget extension missing"

# --- Info.plist --------------------------------------------------------------
BUNDLE_ID="$(plist_value "${APP}/Info.plist" CFBundleIdentifier)"
EXECUTABLE="$(plist_value "${APP}/Info.plist" CFBundleExecutable)"
MIN_OS="$(plist_value "${APP}/Info.plist" MinimumOSVersion)"
SHORT_VERSION="$(plist_value "${APP}/Info.plist" CFBundleShortVersionString)"
DISPLAY_NAME="$(plist_value "${APP}/Info.plist" CFBundleDisplayName)"

for key_name in BUNDLE_ID EXECUTABLE MIN_OS SHORT_VERSION; do
  value="${!key_name}"
  if [[ -z "${value}" ]]; then
    fail "Info.plist ${key_name} is empty (unexpanded build setting?)"
  else
    pass "Info.plist ${key_name} = ${value}"
  fi
done

if [[ -n "${EXPECTED_BUNDLE_ID}" && "${BUNDLE_ID}" != "${EXPECTED_BUNDLE_ID}" ]]; then
  fail "bundle id ${BUNDLE_ID} does not match expected ${EXPECTED_BUNDLE_ID}"
else
  [[ -n "${EXPECTED_BUNDLE_ID}" ]] && pass "bundle id matches build configuration"
fi

info "display name: ${DISPLAY_NAME}"

# --- executable --------------------------------------------------------------
MAIN_BIN="${APP}/${EXECUTABLE}"
if [[ -f "${MAIN_BIN}" ]]; then
  pass "main executable present (${EXECUTABLE})"
  if command -v file >/dev/null 2>&1; then
    ARCH_INFO="$(file -b "${MAIN_BIN}")"
    if grep -q "arm64" <<<"${ARCH_INFO}"; then
      pass "main executable is arm64"
    else
      fail "main executable is not arm64: ${ARCH_INFO}"
    fi
  fi
else
  fail "main executable ${EXECUTABLE} missing"
fi

# --- entitlements ------------------------------------------------------------
if command -v ldid >/dev/null 2>&1 && [[ -f "${MAIN_BIN}" ]]; then
  ENTITLEMENTS="${WORK_DIR}/entitlements.plist"
  ldid -e "${MAIN_BIN}" > "${ENTITLEMENTS}" 2>/dev/null
  if [[ -s "${ENTITLEMENTS}" ]]; then
    pass "main executable carries entitlements"
    APP_ID="$(plist_value "${ENTITLEMENTS}" application-identifier)"
    TEAM_ID="$(plist_value "${ENTITLEMENTS}" com.apple.developer.team-identifier)"
    if [[ "${APP_ID}" == *"\$("* ]]; then
      fail "entitlements contain unexpanded build variables: ${APP_ID}"
    elif [[ -n "${BUNDLE_ID}" && "${APP_ID}" != *"${BUNDLE_ID}"* ]]; then
      fail "application-identifier ${APP_ID} does not match bundle id ${BUNDLE_ID}"
    else
      pass "application-identifier = ${APP_ID}"
    fi
    [[ -n "${TEAM_ID}" ]] && info "team identifier: ${TEAM_ID}"
  else
    fail "main executable has no entitlements (ldid step did not run?)"
  fi
else
  info "ldid not available — skipping entitlement inspection"
fi

# --- packaging hygiene -------------------------------------------------------
if [[ -d "${APP}/_CodeSignature" ]]; then
  fail "_CodeSignature directory left in a fakesigned build"
else
  pass "no stale _CodeSignature directory"
fi
if [[ -f "${APP}/embedded.mobileprovision" ]]; then
  fail "embedded.mobileprovision left in a fakesigned build"
else
  pass "no embedded provisioning profile"
fi

echo
if [[ ${FAILURES} -gt 0 ]]; then
  printf '\033[31m%d of %d checks failed\033[0m\n' "${FAILURES}" "${CHECKS}"
  exit 1
fi
printf '\033[32mAll %d checks passed\033[0m\n' "${CHECKS}"
