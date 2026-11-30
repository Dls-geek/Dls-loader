# Rebranding map

This fork keeps the SideStore installer engine and replaces everything a user
sees or types. The table below is the authoritative old → new mapping; the
rationale for what was deliberately left alone follows it.

## What changed

| Surface | Before (Dls-loader / SideStore) | After (DLS Loader) | Where |
| --- | --- | --- | --- |
| Product name | Dls-loader | DLS Loader | `Shared/Brand.swift`, `CFBundleDisplayName`, `CFBundleName` |
| Short name | SideStore | DLS | `Brand.shortName`, tab and widget copy |
| Bundle identifier | `com.SideStore.SideStore` | `com.dls.loader` | `Build.xcconfig` (`ORG_IDENTIFIER`), Makefile |
| App group | `group.com.SideStore.SideStore` | `group.com.dls.loader` | derived from the bundle id, rendered into entitlements |
| URL scheme | `sidestore` | `dlsloader` (legacy `sidestore` still registered) | `AltStore/Info.plist` |
| Handoff scheme | `sidestore-<bundle-id>` | `dlsloader-<bundle-id>` and `sidestore-<bundle-id>` | `AltStore/Info.plist`, `InstalledApp.swift` |
| VPN profile | `SideStore.conf` | `DLS.conf` | repo root, `project.pbxproj`, export UI |
| VPN label | SideStore VPN | DLS VPN | `UserCustomizationsView.swift` |
| Backup UTI description | SideStore Backup App | DLS Backup App | `SideBackup/Info.plist` |
| Credit | DLS shown as creator | banglar@pirate (creator of DLS) | `Brand.creator`, credits card, Settings footer |
| Repository link shown in app | dls-anon8/Dls-loader | Dls-geek/Dls-loader | `Brand.swift`, footer, issue and About links |
| Version | 0.7.0 (build 7000) | 1.0.0 (build 10000) | `Build.xcconfig` |
| Icon | generic SideStore mark | DLS artwork already in `Assets.xcassets` | `AltStore/Resources` |

Brand strings are centralised in `Shared/Brand.swift`. Changing that one file
updates the credits card, the Settings footer, the About section and every link
that leaves the app.

## What deliberately stayed

These identifiers are internal, are referenced by hundreds of source files, or
are part of the on-disk contract with existing installs. Renaming them would
either break compilation or orphan user data, so they remain SideStore:

| Identifier | Reason |
| --- | --- |
| Xcode target, module and product name (`SideStore`) | 374 Swift files and every storyboard reference `customModule="SideStore"`; `@testable import` and the ObjC runtime name depend on it. |
| `SideStore.xcarchive`, `SideStore.ipa` in the Makefile | Build-internal paths; the pipeline renames the finished artifact to `DLS-Loader.ipa`. |
| `appSupportSubdirectory = "SideStore"` | Existing installs keep their database, certificates and pairing files in that directory; renaming it would look like a fresh install. |
| `ALTPairingFile` resource name | The pairing-file format and its documentation refer to this name. |
| `org.sidestore.mobiledevicepairing` UTI | Pairing files produced by SideStore tooling must still open in this app. |
| Logger subsystems (`com.SideStore.SideStore`) | Matches `OSLogPreferences` in `Info.plist`; changing one without the other silently loses log levels. |
| `sidestore-` prefix on resigned apps | Resigned third-party apps advertise this scheme; the engine detects and opens them by prefix. |
| `_altserver._tcp` Bonjour service | Wire protocol with AltServer-compatible helpers. |

## Licence obligation

The engine is AGPL-3.0. Rebranding and redistributing a modified build is
permitted, but the source of the modified build must remain available under the
same licence, and the original notices must be preserved. `LICENSE` is
unchanged, the About screen credits the SideStore engine, and this repository is
the corresponding source for the published IPA.
