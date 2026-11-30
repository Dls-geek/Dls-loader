#!/usr/bin/env bash
#
# fetch-deps.sh — materialise the two local Swift packages the Xcode project
# references from Dependencies/ (SideSign, minimuxer).
#
# The repository ships .gitmodules entries but no gitlinks in the source
# snapshot, so `git submodule update --init` is a no-op on a plain checkout and
# `xcodebuild` fails at package resolution. This script is the single source of
# truth used by both the Makefile and CI: it tries git first and falls back to a
# pinned tarball, then verifies that the checkout actually contains the package
# manifest.
#
# Usage: scripts/fetch-deps.sh [--force]

set -euo pipefail

SIDESIGN_SHA="a731c0d5a9a6617c7b385ae493e07ffb7f81cd5d"
MINIMUXER_SHA="98c3c79982f813878e922ab42f9545314a700f0c"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEPS_DIR="${ROOT_DIR}/Dependencies"

FORCE=0
if [[ "${1:-}" == "--force" ]]; then
  FORCE=1
fi

log()  { printf '  [deps] %s\n' "$*"; }
fail() { printf '  [deps] ERROR: %s\n' "$*" >&2; exit 1; }

fetch_tarball() {
  local name="$1" repo="$2" sha="$3" dest="$4"
  local url="https://github.com/${repo}/archive/${sha}.tar.gz"
  local tmp
  tmp="$(mktemp -d)"

  log "downloading ${name} @ ${sha:0:7}"
  curl -fsSL --retry 3 --retry-delay 2 "${url}" -o "${tmp}/archive.tar.gz" \
    || fail "could not download ${url}"

  rm -rf "${dest}"
  mkdir -p "${dest}"
  tar -xzf "${tmp}/archive.tar.gz" --strip-components=1 -C "${dest}" \
    || fail "could not extract ${name} archive"
  rm -rf "${tmp}"
}

fetch_dependency() {
  local name="$1" path="$2" repo="$3" sha="$4"

  if [[ ${FORCE} -eq 0 && -f "${path}/Package.swift" ]]; then
    log "${name} already present"
    return 0
  fi

  # Prefer a real submodule checkout when the working tree is a git repository
  # that actually records the gitlink.
  if [[ -d "${ROOT_DIR}/.git" ]]; then
    log "trying git submodule for ${name}"
    if git -C "${ROOT_DIR}" submodule update --init --recursive "Dependencies/${name}" >/dev/null 2>&1 \
       && [[ -f "${path}/Package.swift" ]]; then
      log "${name} checked out via git submodule"
      return 0
    fi
    log "git submodule unavailable for ${name}; using pinned archive"
  fi

  fetch_tarball "${name}" "${repo}" "${sha}" "${path}"

  [[ -f "${path}/Package.swift" ]] \
    || fail "${name} checkout is missing Package.swift (wrong archive layout?)"
  log "${name} ready"
}

mkdir -p "${DEPS_DIR}"

fetch_dependency "SideSign"   "${DEPS_DIR}/SideSign"   "SideStore/SideSign"   "${SIDESIGN_SHA}"
fetch_dependency "minimuxer"  "${DEPS_DIR}/minimuxer"  "SideStore/minimuxer"  "${MINIMUXER_SHA}"

# Guard against API drift: these symbols are referenced directly by AppConstants.
[[ -f "${DEPS_DIR}/SideSign/Sources/Constants.swift" ]] \
  || fail "SideSign does not expose Sources/Constants.swift"
[[ -f "${DEPS_DIR}/minimuxer/Common/MinimuxerConstants.swift" ]] \
  || fail "minimuxer does not expose Common/MinimuxerConstants.swift"

log "all dependencies ready"
