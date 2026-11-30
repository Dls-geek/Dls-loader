//
//  Brand.swift
//  DLS Loader
//
//  Single source of truth for every user-facing brand value.
//  Change the values here (and the icon in AltStore/Resources/Icons.xcassets)
//  to re-skin the app without touching individual screens.
//

import Foundation

public enum Brand {
    /// Full product name shown in the UI, Settings and the App Store listing.
    public static let name = "DLS Loader"

    /// Short form used where horizontal space is tight (widgets, tab labels).
    public static let shortName = "DLS"

    /// One-line positioning statement.
    public static let tagline = "Sideload anything. Stay in control."

    /// Name shown on the credits card and in the footer.
    public static let creator = "DLS"

    /// Repository shown in Settings and linked from the credits card.
    public static let githubDisplay = "github.com/dls-anon8/Dls-loader"
    public static let githubURL = URL(string: "https://github.com/dls-anon8/Dls-loader")!
    public static let issuesURL = URL(string: "https://github.com/dls-anon8/Dls-loader/issues")!
    public static let websiteURL = URL(string: "https://github.com/dls-anon8/Dls-loader")!

    /// Legal / attribution. The engine is SideStore, licensed under AGPL-3.0.
    public static let copyright = "© 2026 DLS"
    public static let upstreamCredit = "Powered by the SideStore engine (AGPL-3.0)"

    /// Bundle identifier actually used at runtime (never hard-code it twice).
    public static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.dls.loader"
    }

    /// App group shared with the widget and backup helper.
    public static var appGroupIdentifier: String {
        "group." + bundleIdentifier
    }
}
