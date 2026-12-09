//
//  ForkTests.swift
//  MastodonTests
//
//  masto.nyc fork: tests for the fork's own delta. Each one covers a way an upstream merge can
//  undo part of the fork without breaking the build. See FORK.md "Tests".
//

import XCTest
import UIKit
import SwiftUI
@testable import Mastodon
import MastodonAsset
import MastodonCommon
import MastodonCore
import MastodonSDK

@MainActor
final class ForkTests: XCTestCase {

    /// The app group is read in Swift and declared in six entitlements files. If they disagree the
    /// extensions cannot see the app's accounts, which shows up as an empty share sheet and
    /// widgets that never sign in, not as a crash.
    func testAppGroupComesFromForkConfig() {
        XCTAssertEqual(AppName.groupID, ForkConfig.appGroupID)
        XCTAssertEqual(AppName.groupID, "group.nyc.masto.ios")
    }

    /// The built bundle is ours, not upstream's: what tools/fork_identity.py writes is what ships.
    func testBundleIdentityIsOurs() {
        XCTAssertEqual(Bundle.main.bundleIdentifier, "nyc.masto.ios")
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, ForkConfig.appName)
    }

    func testUserAgentIsDistinguishableFromUpstream() {
        XCTAssertNotEqual(ForkConfig.userAgentProduct, "mastodon-ios")
        XCTAssertTrue(ForkConfig.userAgentProduct.hasSuffix("-ios"))
    }

    /// Sign-up and log-in both go to the fixed server; the welcome screen never asks the catalog.
    func testWelcomeUsesOnlyOurServer() {
        let model = WelcomeViewModel()
        var completed = false
        model.downloadDefaultServer { completed = true }
        XCTAssertTrue(completed, "the fork's server is known up front; nothing should be fetched")
        XCTAssertEqual(model.randomDefaultServer?.domain, ForkConfig.instanceDomain)
        XCTAssertEqual(model.pickRandomDefaultServer()?.domain, ForkConfig.instanceDomain)
    }

    /// Neighbors is a bottom-bar tab. Upstream folds the local timeline back into Home whenever the
    /// bottom bar shows, and a merge that restores that would make the tab vanish on every iPhone.
    func testNeighborsIsOnTheBottomBar() {
        let tab = MastodonTabViewRouter.MastodonTab.localFeed
        XCTAssertFalse(tab.hideFromBottomBar)
        XCTAssertEqual(tab.defaultTabBarVisibility, .visible)
        XCTAssertTrue(ForkTabs.isOnBottomBar(tab))
        XCTAssertEqual(tab.title, ForkConfig.neighborsTabTitle)
        XCTAssertEqual(ForkTabs.openingTab(isLocalTimelineAvailable: true), .localFeed)
        XCTAssertEqual(ForkTabs.openingTab(isLocalTimelineAvailable: false), .home)
    }

    /// The welcome logo sits in a 300pt-wide image view with no height constraint, so it takes the
    /// image's own height. Upstream's wordmark was 300x77pt; anything else moves the buttons.
    func testWelcomeLogoKeepsUpstreamsProportions() throws {
        let image = try XCTUnwrap(Asset.Scene.Welcome.mastodonLogo.image as UIImage?)
        XCTAssertEqual(image.size.width, 300, accuracy: 1)
        XCTAssertEqual(image.size.height, 77, accuracy: 1)
    }
}
