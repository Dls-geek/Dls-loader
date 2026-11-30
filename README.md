# DLS Loader

DLS Loader is an on-device iOS sideloading app. It installs, resigns and refreshes
`.ipa` files on a non-jailbroken iPhone or iPad using your own Apple ID, and it
keeps working after a reboot by refreshing apps in the background.

The installer engine is the open-source **SideStore** engine (itself a fork of
AltStore), using the official [0.7.0-alpha source baseline](https://github.com/SideStore/SideStore/releases/tag/0.7.0-alpha)
(source commit `6032424a`). DLS branding, credits, UI, bundle identity and build
workflow are layered over that source.

---

## Build `DLS-Loader.ipa` without a Mac

The repository ships a GitHub Actions pipeline that builds and verifies the IPA on
a hosted macOS runner.

1. Fork or clone this repository on GitHub.
2. Open **Actions → Build DLS Loader IPA → Run workflow**.
3. Wait roughly 10–15 minutes for the green checkmark.
4. Download **DLS-Loader-ipa** from the run's *Artifacts* section (or grab the
   `DLS-Loader.ipa` attached to the release the workflow publishes).

The workflow fails loudly if the helper IPA, the widget extension, the entitlements
or the bundle layout are wrong — see `scripts/verify-ipa.sh`.

## Build locally (macOS)

Requirements: macOS with Xcode 16 or newer, Homebrew, `ldid`, and the two pinned
Swift packages (fetched automatically).

```bash
brew install ldid xcbeautify
bash scripts/fetch-deps.sh        # materialises Dependencies/SideSign + minimuxer
make build                        # xcodebuild archive -> SideStore.xcarchive
make fakesign                     # ldid with generated entitlements
make ipa                          # zips Payload -> SideStore.ipa
mv SideStore.ipa DLS-Loader.ipa
make verify-ipa                   # structural validation
```

`make build` already runs the dependency fetch, so `scripts/fetch-deps.sh` is only
needed for a first-time or repaired checkout.

## Configuration

All identifiers derive from two values in `Build.xcconfig` and the matching
variables at the top of the `Makefile`:

| Setting | Default | Effect |
| --- | --- | --- |
| `ORG_IDENTIFIER` | `com.dls` | Bundle id becomes `com.dls.loader` |
| `BUNDLE_ID_SUFFIX` | *(empty)* | Appended to the bundle id, e.g. `.beta` |
| `DEVELOPMENT_TEAM` | `XYZ0123456` | Team id embedded in fakesigned entitlements |

Entitlements are generated at packaging time from these values, so the app group
(`group.<bundle-id>`) always matches the binary. Override on the command line:

```bash
make build BUNDLE_ID_SUFFIX=.beta DEVELOPMENT_TEAM=ABCDE12345
make fakesign BUNDLE_ID_SUFFIX=.beta DEVELOPMENT_TEAM=ABCDE12345
```

Brand strings live in one place: `Shared/Brand.swift`.

## Network transport security

App Transport Security matches the upstream 0.7.0-alpha source and allows
arbitrary HTTP connections. Prefer HTTPS for public sources, IPA downloads and
custom Anisette servers; local SideJIT and device-discovery connections may use
HTTP.

## Install

Sideload `DLS-Loader.ipa` with AltServer, Sideloadly or SideStore. On first launch
the app asks for a pairing file and an Apple ID; both stay on the device.

## Project layout

```
AltStore/            UIKit app shell: browse, app detail, my apps, settings
SideStore/           installer engine: auth, signing, pipelines, pairing, VPN
AltWidget/           home/lock screen widget extension
SideBackup/          helper app embedded as SideBackup.ipa for app backups
Shared/              models, extensions and Brand.swift shared by the targets
scripts/             dependency fetch, entitlements rendering, IPA verification
docs/                gap analysis and the old → new rebranding map
Dependencies/        pinned Swift packages (SideSign, minimuxer) — fetched, not vendored
```

## Credits and licence

DLS Loader is built on the SideStore engine, which is built on AltStore by
Riley Testut. Both are licensed under the **AGPL-3.0**; see `LICENSE`. If you
distribute a modified build, you must publish the corresponding source.

DLS branding, interface copy and documentation: banglar@pirate.
The displayed project link is github.com/Dls-geek/Dls-loader.
