//
//  ForkApp.swift
//  Mastodon
//
//  masto.nyc fork: app-side helpers for the fork's delta. A new file inside a synchronized
//  group, so it needs no project.pbxproj entry and can never conflict. See FORK.md.
//

import Foundation
import MastodonCommon
import MastodonSDK

extension Mastodon.Entity.Server {
    /// The one server this app signs up to and logs in to.
    static var forkServer: Mastodon.Entity.Server {
        Mastodon.Entity.Server(
            domain: ForkConfig.instanceDomain,
            instance: Mastodon.Entity.Instance(domain: ForkConfig.instanceDomain)
        )
    }
}

/// Tab decisions for the Neighbors tab, kept out of upstream's router so the edits there stay
/// one line each.
@MainActor
enum ForkTabs {
    /// The app opens on Neighbors, the local timeline, when the server offers one.
    static func openingTab(isLocalTimelineAvailable: Bool) -> MastodonTabViewRouter.MastodonTab {
        isLocalTimelineAvailable ? .localFeed : .home
    }

    /// Upstream only shows the local timeline as a tab in the iPad sidebar, and folds it back into
    /// Home's feed switcher whenever the bottom bar is showing. Neighbors lives on the bottom bar,
    /// so it must never be folded away.
    static func isOnBottomBar(_ tab: MastodonTabViewRouter.MastodonTab) -> Bool {
        !tab.hideFromBottomBar
    }
}
