//
//  ForkConfig.swift
//  MastodonCommon
//
//  masto.nyc fork: single source of truth for everything that differs between this fork
//  (Masto NYC) and upstream mastodon/mastodon-ios.
//

import Foundation

/// Everything particular to the masto.nyc fork.
///
/// Rule of thumb for keeping upstream merges cheap: put the *value* here, and keep the edit
/// inside an upstream file down to a one-liner that reads from this type. FORK.md lists every
/// upstream file this fork touches.
///
/// This lives in `MastodonCommon` because every target (the app, the SDK modules and every
/// extension) can already import it, and because it is a new file in a new folder of a Swift
/// package, so it is compiled without any change to `project.pbxproj` and can never conflict.
public enum ForkConfig {

    /// The only server this app talks to. Signup and login are both locked to it.
    public static let instanceDomain = "masto.nyc"

    /// Base URL of `instanceDomain`, without a trailing slash.
    public static let instanceURL = URL(string: "https://\(instanceDomain)")!

    /// User-visible name of the app.
    public static let appName = "Masto NYC"

    /// Shared app group for the app and its extensions. Must match every `.entitlements` file and
    /// the identifiers `tools/fork-identity.sh` writes into the Xcode project.
    public static let appGroupID = "group.nyc.masto.ios"


    /// Product token for the `User-Agent` header, sent as `<product>/<version>`.
    ///
    /// Upstream sends `mastodon-ios/<version>`. This fork must be distinguishable from it, so that
    /// masto.nyc's logs, rate limiting and any per-client debugging can tell the two apart, and so
    /// other instances do not attribute this client's traffic to the official app. The `-ios`
    /// suffix keeps the platform visible and anything already matching `*-ios/*` keeps working.
    /// No device model or OS version: upstream sends none, and it would only be a fingerprinting
    /// signal.
    public static let userAgentProduct = "masto-nyc-ios"

    /// OAuth client name, as it appears in a user's "Authorized apps" list on the server.
    #if DEBUG
    public static let oauthClientName = "Masto NYC for iOS (Development)"
    #else
    public static let oauthClientName = "Masto NYC for iOS"
    #endif

    /// OAuth client website.
    public static let oauthClientWebsite = "https://github.com/\(githubRepo)"

    /// `owner/repo` of this fork.
    public static let githubRepo = "Five-Borough-Fedi-Project/masto.nyc-ios"

    /// "Contribute" link in Settings > About.
    public static let githubURL = URL(string: "https://github.com/\(githubRepo)")!

    /// The app's privacy policy, which is masto.nyc's.
    public static let privacyPolicyURL = URL(string: "https://\(instanceDomain)/privacy-policy")!

    /// Title of the local timeline tab. The local timeline is what this fork is for, so it gets
    /// its own tab with its own name. English only, like the rest of the fork's new strings; see
    /// FORK.md "Known gaps".
    public static let neighborsTabTitle = "Neighbors"

    /// SF Symbols for the two timeline tabs. Both are buildings on purpose: a New Yorker already
    /// lives in a building, so Home is one block and Neighbors is a block of blocks.
    public static let homeTabSymbol = "building"
    public static let neighborsTabSymbol = "building.2"

    /// Web Push relay that turns server pushes into APNs notifications.
    ///
    /// Upstream's relay at app.joinmastodon.org signs APNs requests for *their* bundle ID with
    /// *their* key, so it cannot deliver to this app. Until masto.nyc runs its own relay (see
    /// FORK.md "Push notifications") this is nil and upstream's endpoint stays in use, which means
    /// subscriptions succeed and notifications silently never arrive.
    public static let pushRelayEndpoint: String? = nil

    /// - Returns: true if `domain` is `instanceDomain`, case-insensitively.
    public static func isOurInstance(_ domain: String) -> Bool {
        instanceDomain.caseInsensitiveCompare(domain) == .orderedSame
    }
}
