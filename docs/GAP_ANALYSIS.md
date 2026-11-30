# DLS Loader — IPA gap analysis

Audit of the source tree as delivered (`Dls-loader-main`), with the status of each
gap after this change set. Evidence is file-and-line based; every "Fixed" row has a
corresponding change in this repository.

Scope note: this environment is Linux and has no Xcode toolchain, so the audit is
static (project graph, build scripts, plists, entitlements, Swift symbol usage,
dependency APIs). Compilation and archiving run in the GitHub Actions pipeline,
which now validates the produced IPA before uploading it.

Severity: **S1** build-breaking or data-corrupting · **S2** user-visible breakage ·
**S3** hygiene / maintainability.

---

## 1. Build and packaging

| # | Sev | Gap | Evidence | Status |
| --- | --- | --- | --- | --- |
| 1 | S1 | The two local Swift packages the project links are absent, and `.gitmodules` records no gitlinks in the tree, so `git submodule update --init` populates nothing. Any local `xcodebuild` fails at package resolution; only the CI workflow had an inline curl workaround. | `.gitmodules`, `AltStore.xcodeproj/project.pbxproj` (`XCLocalSwiftPackageReference "Dependencies/SideSign"`, `"Dependencies/minimuxer"`), no `Dependencies/` directory | **Fixed** — `scripts/fetch-deps.sh` (git → pinned tarball fallback, manifest verification), wired into `make build` and CI |
| 2 | S1 | `ipa-sidebackup` swallowed archive failures: `zip ... \|\| popd` returns success when `popd` succeeds, and `build/` was never created. A clean local build produced no `build/SideBackup.ipa` yet reported success. | `Makefile` `ipa-sidebackup` target | **Fixed** — `mkdir -p`, `set -e` pipeline, explicit output assertion |
| 3 | S1 | The workflow copied `build/SideBackup.ipa` into the app with no existence check, so a missing helper surfaced as a `cp` error after a full archive. | `.github/workflows/build-dls-loader.yml` | **Fixed** — dedicated "Verify helper IPA was produced" step with `::error::` |
| 4 | S1 | `SideBackup` was fakesigned with `SideBackup/SideBackup.entitlements`, which contains the literal string `group.$(APP_GROUP_IDENTIFIER)`. `ldid` does not expand Xcode build settings, so the helper shipped with an invalid app-group entitlement — exactly the entitlement the step exists to preserve. | `SideBackup/SideBackup.entitlements:7`, `Makefile` `fakesign-sidebackup` | **Fixed** — entitlements rendered with real values in `scripts/render-entitlements.sh` |
| 5 | S1 | Entitlement plists hard-coded `XYZ0123456` and `com.SideStore.SideStore`. The Makefile advertises `DEVELOPMENT_TEAM` / `ORG_IDENTIFIER` overrides, but any override produced entitlements that did not match the binary (wrong app group, wrong team). | `AltStore/Resources/ReleaseEntitlements.plist`, `AltWidget/Resources/ReleaseEntitlements.plist` | **Fixed** — generated from build settings; static plists deleted |
| 6 | S2 | `BUNDLE_ID_SUFFIX` was passed to `xcodebuild` but never referenced in the xcconfig, so the knob silently did nothing. | `Makefile:188-190` vs `Build.xcconfig:19` | **Fixed** — `BASE_BUNDLE_ID = $(ORG_IDENTIFIER).loader$(BUNDLE_ID_SUFFIX)` |
| 7 | S2 | No validation of the packaged IPA: a build missing the widget, the helper IPA or entitlements would upload successfully. | workflow upload step | **Fixed** — `scripts/verify-ipa.sh`, run in CI and via `make verify-ipa` |
| 8 | S3 | Workflow had no timeout, no package cache, published a release on every push, and uploaded logs only on failure. | workflow | **Fixed** — 45-min timeout, SPM cache, release restricted to `main`/`master`, logs always uploaded |

## 2. Product behaviour

| # | Sev | Gap | Evidence | Status |
| --- | --- | --- | --- | --- |
| 9 | S2 | Every support and documentation URL was replaced with `about:blank`: pairing help, error-code docs, website, GitHub, issues and Discord all opened a blank page. | `SideStore/AppConstants.swift:132-137` | **Fixed** — real destinations restored |
| 10 | S2 | The app shipped with no working store: the default source was `about:blank` and the community source was `https://localhost/dls-loader`, which can never resolve on a device. Browse was empty on first launch and "known sources" fetched nothing. | `AppConstants.swift:33-34`, `UpdateKnownSourcesOperation.swift:13`, `Source.swift:16` | **Fixed** — restored the official 0.7.0-alpha source endpoints and network fetch for recommended/blocked sources |
| 11 | S3 | The fallback app icon pointed at `about:blank`, so apps without icons rendered blank. | `AppConstants.swift:35`, `StoreApp.swift:683` | **Fixed** — real fallback icon URL |
| 12 | S2 | Bundle identifier `com.SideStore.SideStore` and URL scheme `sidestore` collided with upstream SideStore: the two apps cannot coexist, and the default source's first entry (SideStore itself) would replace the running app. | `Build.xcconfig`, `AltStore/Info.plist` | **Fixed** — `com.dls.loader`, `dlsloader` scheme; legacy `sidestore` kept registered for existing links |
| 13 | S3 | `UIRequiredDeviceCapabilities` declared `armv7` on an arm64-only, iOS 15+ app. | `AltStore/Info.plist` | **Upstream parity** — restored the 0.7.0-alpha `armv7` declaration; validate the supported device set on hardware |
| 14 | S3 | No privacy manifest despite using required-reason APIs (UserDefaults, file timestamps, disk space). | absent `PrivacyInfo.xcprivacy` | **Fixed** — `AltStore/Resources/PrivacyInfo.xcprivacy` |
| 15 | S3 | `trustedapps.json` was referenced by the project but neither bundled nor read by any code, so its allowlist had no effect. | `project.pbxproj`, no Swift references | **Fixed** — removed the inert allowlist; DLS remains able to sideload apps without an unenforced trust policy |
| 16 | S3 | No localization resources; broad UI copy is English-only. | no `*.lproj` | **Open (locale decision)** — staged extraction and translation require the target languages and review owners; avoid mass-changing hundreds of UI strings without that scope |
| 17 | S2 | App Transport Security is disabled app-wide (`NSAllowsArbitraryLoads`). | `AltStore/Info.plist` | **Upstream parity** — retained SideStore 0.7.0-alpha behavior to match the requested source baseline; public HTTP is permitted, so HTTPS is recommended |

## 3. Repository hygiene

| # | Sev | Gap | Evidence | Status |
| --- | --- | --- | --- | --- |
| 18 | S2 | `.gitignore` ignored `*.md`, `*.sh`, `*.txt`, `*.pdf` and `*.zip`, so documentation and build scripts could not be committed. | `.gitignore` | **Fixed** — explicit negations for `README.md`, `docs/**`, `scripts/*.sh` |
| 19 | S3 | The README described unpacking `Dls-loader-source_v2.zip`, a file that is not in the repository, so the documented steps could not be followed. | `README.md` | **Fixed** — rewritten around the actual pipeline |
| 20 | S3 | `CodeSigning.xcconfig` is local/ignored but had a dangling Xcode project reference. | `project.pbxproj`, `.gitignore` | **Fixed** — removed the missing project reference while preserving the optional include and tracked sample for local signing |
| 21 | S3 | The bundled WireGuard profile contains a fixed private key shared by every build; the EMProxy bind host is configurable. | `DLS.conf`, `ConnectionConfigView.swift`, `EMProxyWrapper.swift` | **Open (protocol change)** — clarified that the key is public/shared, not a secret. Per-install rotation needs matching peer provisioning in Minimuxer and backward-compatibility planning |

## 4. Branding and identity (this change set)

| # | Gap | Status |
| --- | --- | --- |
| 22 | Visible copy still said "Dls-loader" with inconsistent capitalisation across 54 UI files. | **Fixed** — normalised to "DLS Loader" |
| 23 | DLS was shown as the creator label, so the actual creator credit was missing; repository links did not use the requested display destination. | **Fixed** — `Shared/Brand.swift` credits `banglar@pirate` as DLS's creator and displays `github.com/Dls-geek/Dls-loader`; the SideStore engine remains separately credited. |
| 24 | Residual SideStore branding in user-visible places: "SideStore VPN" copy, `SideStore.conf` export, Info.plist URL names. | **Fixed** — "DLS VPN", `DLS.conf`, DLS URL names |
| 25 | Brand values were scattered across screens with no single source of truth. | **Fixed** — `Shared/Brand.swift`; change the file to re-skin |
| 26 | No statement of the upstream licence in the product surface. | **Fixed** — README and Settings credit the SideStore engine (AGPL-3.0) |

---

## Verification performed

- Parsed `AltStore.xcodeproj/project.pbxproj`: target membership, synchronized
  groups, build phases, package references, script phase and build settings.
- Cross-checked every `AppConstants.*` symbol used against the pinned SideSign and
  minimuxer APIs (including `MinimuxerConstants` re-export via
  `public typealias`), to rule out compile breaks from the dependency pins.
- Validated all modified plists parse (`plistlib`), and all modified storyboards
  remain well-formed XML.
- Confirmed the CI dependency pins resolve: `SideSign@a731c0d`, `minimuxer@98c3c79`.
- Confirmed source and documentation URLs return HTTP 200 with valid source JSON.

Not performed here: `xcodebuild` archive, code signing and on-device launch — these
require macOS with Xcode. The pipeline performs them and now gates the upload on
`scripts/verify-ipa.sh`.
