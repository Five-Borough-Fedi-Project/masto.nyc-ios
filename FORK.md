# Fork notes

A fork of [mastodon/mastodon-ios](https://github.com/mastodon/mastodon-ios), rebranded as
Masto NYC and locked to masto.nyc. It is the iOS sibling of
[masto.nyc-android](https://github.com/Five-Borough-Fedi-Project/masto.nyc-android) and carries
the same changes, built the same way and maintained by the same kind of automation.

Everything below exists to keep pulling upstream cheap. The fewer upstream lines we touch, the
less there is to reconcile.

## Conventions

Fork-specific values belong in
[`ForkConfig.swift`](MastodonSDK/Sources/MastodonCommon/Fork/ForkConfig.swift), not scattered
through upstream files. It holds the server domain, the app group, the User-Agent token and
anything else particular to us. It lives in `MastodonCommon` because the app, every SDK module
and every extension can import it, and because it is a new file in a Swift package, so it is
compiled without touching `project.pbxproj` and can never conflict. When an upstream file needs
one of those values, import `MastodonCommon` and read it, which keeps the edit to a line or two.

App-side helpers go in `Mastodon/Scene/Fork/`, and the fork's tests in `MastodonTests/Fork/`.
Both sit inside Xcode *synchronized* folders, so new files there are part of their target with
no project file entry. Never add a file anywhere that would need a `project.pbxproj` edit.

**The fork changes nothing in `project.pbxproj`, any `Info.plist` or any `.entitlements` file
except what [`tools/fork_identity.py`](tools/fork_identity.py) writes.** That rule is what lets
the sync settle conflicts in those files for free; see [App identity](#app-identity). If a change
seems to need anything else in them, it needs a different design.

Don't delete upstream files, even unreachable ones. `MastodonPickServerViewController`,
`MastodonLoginViewController`, `EducationViewController` and their view models are unreachable
now, but they stay, because deleting a file upstream still maintains turns every future change
to it into a modify/delete conflict. The same goes for the old icon assets inside `AppIcon.icon`
and the Mastodon wordmark PDF in the welcome logo's image set: no longer referenced, still there.

Where an edit to an upstream file isn't self-explanatory, mark it with a `// masto.nyc fork:`
comment so it's clear during a merge that the line is ours on purpose.

New strings are English literals in `ForkConfig`, not entries in upstream's string catalogs. See
[Known gaps](#known-gaps).

## Merging upstream

```bash
git remote add upstream https://github.com/mastodon/mastodon-ios
git fetch upstream --no-tags upstream 'refs/tags/2026.09:refs/tags/2026.09'
git merge 2026.09
# if project.pbxproj, an Info.plist or an .entitlements file conflicts:
git checkout --theirs -- <file> && python3 tools/fork_identity.py && git add <file>
```

Merge upstream's release tags (`YYYY.MM`), not `develop` and not their per-build tags
(`2026.09-8294`, `build-355`). Don't push upstream's tags here: `deploy-main.yml` names builds
after the last `vX.Y.Z` tag, and a stray upstream tag in the namespace is one typo from becoming a
version number. The weekly sync does all of this; see [docs/FORK_SYNC.md](docs/FORK_SYNC.md).

Conflicts should be confined to the files below.

## Upstream files this fork touches

| File | Change |
| --- | --- |
| `Mastodon.xcodeproj/project.pbxproj` | bundle IDs and match profile names, by `tools/fork_identity.py`, see [App identity](#app-identity) |
| `Mastodon/Info.plist`, `ShareActionExtension/Info.plist` | display name and URL type name, by the same script |
| `*/*.entitlements` (six) | app group, and `applinks:masto.nyc` in place of mastodon.social/.online, by the same script |
| `MastodonSDK/.../MastodonCommon/AppName.swift` | `groupID` reads `ForkConfig.appGroupID` |
| `MastodonSDK/.../MastodonCore/Service/API/APIService.swift` | `User-Agent`, see [below](#user-agent) |
| `MastodonSDK/.../MastodonCore/Service/API/APIService+App.swift` | OAuth client name and website |
| `MastodonSDK/.../MastodonCore/AppSecret.swift` | push relay endpoint, see [below](#push-notifications) |
| `Mastodon/Scene/Onboarding/Welcome/WelcomeViewModel.swift` | the server is fixed; no catalog request |
| `Mastodon/Scene/Onboarding/Welcome/WelcomeViewController.swift` | no server picker or "Learn more"; log in goes straight to OAuth on masto.nyc |
| `Mastodon/Scene/Onboarding/Privacy/PrivacyTableViewController.swift` | the app privacy policy is masto.nyc's |
| `.../Common Components/Views/Settings/AboutMastodonView.swift` | "Contribute" points at this repo |
| `.../MastodonTabViewRouter.swift`, `.../MastodonMainTabView.swift` | the Neighbors tab, see [below](#neighbors-is-its-own-tab) |
| `.../Profile/ProfileMainMenuView.swift` | one account per install, see [below](#one-account-per-install) |
| `AppIcon.icon/icon.json`, `OpenInActionExtension/.../MastodonActionExtensionIcon@3x.png` | replaced artwork, see [Artwork](#artwork) |
| `MastodonSDK/.../Scene/Welcome/mastodon.logo.imageset/Contents.json` | replaced welcome logo |
| `README.md` | repo docs |

`...` is `Mastodon/In Progress New Layout and Datamodel` for app paths and `Sources` for SDK
paths. `tools/ci/check-delta.sh` checks each of these rows, so an upstream merge that reverts one
fails CI rather than shipping.

These are new files, so they can never conflict: `ForkConfig.swift`, `Mastodon/Scene/Fork/`,
`MastodonTests/Fork/`, `fork/` (release lanes), `tools/`, `deploy/`, `.dsh/`, `.rerere/`, the
`*-fork.yml` and fork workflows under `.github/workflows/`, `FORK.md`, `AGENTS.md`, `SETUP.md`,
`docs/`, and the new images in `AppIcon.icon/Assets/` and the welcome logo's image set.

Upstream's own workflows (`build-only.yml`, `deploy-appstore.yml`, the Crowdin pair) and
`fastlane/` are untouched. Their triggers are upstream's branch names, their runner label and
their repository name, none of which match here, so they never run. Leaving them alone is cheaper
than carrying edits to them.

### App identity

Apple keys an app on its bundle IDs, its app group and its associated domains. Upstream writes
all of them literally into `project.pbxproj`, the entitlements and the Info.plists, and on iOS
there is no equivalent of the Android fork's `fork.gradle`: a target's own build settings beat
any `.xcconfig`, so `PRODUCT_BUNDLE_IDENTIFIER` cannot be overridden from a file of ours. The
only way to change it in the repo is to edit it in place.

So the edit is mechanical. `tools/fork_identity.py` rewrites `org.joinmastodon.app` to
`nyc.masto.ios` across the six app and extension targets (and with it the
`match AppStore <bundle id>` profile names), sets the app group to `group.nyc.masto.ios`, swaps
the associated domains for `applinks:masto.nyc`, and gives the app a `CFBundleDisplayName` of
Masto NYC. It is idempotent, and `--check` reports anything missing without changing anything,
which is what CI runs.

How often does that collide with upstream? Measured over upstream's last eleven releases
(2025.06 to 2026.08), applying the script to one release and merging the next: ten merged
cleanly, and one, 2026.01 into 2026.02, conflicted in `project.pbxproj`, because upstream
removed a build setting two lines from a bundle ID. Taking upstream's file and re-running the
script settled it exactly. The sync does that automatically for any of these files, before rerere
or the agent see them.

Deliberately not in the script:

- `DEVELOPMENT_TEAM` stays upstream's `5Z4GVSS33P` in the project. It is the same for every
  target, so the release lane passes ours on the xcodebuild command line from the
  `APPLE_TEAM_ID` variable, and the repo never carries it.
- The test bundles (`org.joinmastodon.MastodonTests`) ship nowhere.
- The home screen quick action types in `Info.plist` (`org.joinmastodon.app.new-post`) are
  matched by string in `SceneDelegate.swift` and are not anything Apple checks.
- The keychain service names and dispatch queue labels in Swift. They are not identity Apple
  enforces, and the keychain is already per-team.
- The `mastodon://` URL scheme. See [Known gaps](#known-gaps).

### User-Agent

Upstream sends `mastodon-ios/<version>`, which would make this fork indistinguishable from the
official app in anyone's server logs. We send `masto-nyc-ios/<version>`, from
`ForkConfig.userAgentProduct`.

Upstream sets it in one place, the `URLSessionConfiguration` in `APIService.init`, which covers
every API call. Images go through AlamofireImage's and SDWebImage's own sessions, which send
those libraries' default User-Agent, as they do upstream. Alamofire's names the executable and
bundle ID, which is now `Mastodon/<version> (nyc.masto.ios; ...)`: identifiable as this fork by
the bundle ID, and not worth an edit to change the executable name.
CI greps every target's Swift for a `"mastodon-ios/"` literal coming back, and `ForkTests`
checks the token.

The `-ios` suffix keeps the platform visible to admins. No device model or OS version, because
upstream sends none and it would only hand every instance a fingerprinting signal.

There is no check on the built binary, unlike Android's dex scan: Swift stores strings of up to
15 bytes inline in instructions rather than in a string table, so neither token is guaranteed to
show up to `strings(1)`.

### Signup and login go to masto.nyc

The welcome screen keeps upstream's layout, with the server-picking parts hidden rather than
removed. "Join masto.nyc" is upstream's "join the default server" button, given our server
instead of one drawn at random from joinmastodon.org's list, so `WelcomeViewModel` never asks
for that list. "Pick another server" and "Learn more" (an explainer about choosing a server) are
hidden. "Log in" skips upstream's server search screen and starts OAuth against masto.nyc
directly.

Hiding the buttons is one line, where removing them from the view hierarchy would mean editing
the stack view's setup and every constraint that mentions them.

### Neighbors is its own tab

Upstream already has a tab for the local timeline, `.localFeed`, but shows it only in the iPad
sidebar; on a phone it is folded into Home's feed switcher, and whenever the bottom bar is
showing, `moveSidebarFeedToHome` moves a selected local tab back into Home. The local timeline
is what this fork is for, so here it is the first tab on every device, called Neighbors, and the
app opens on it.

The changes are all one-liners: `.localFeed` moved to the front of `tabs`, made visible on the
bottom bar, named from `ForkConfig.neighborsTabTitle`, and exempted from being folded into Home
(`ForkTabs.isOnBottomBar`). The opening tab is decided by `ForkTabs.openingTab`, falling back to
Home on a server that turns the local timeline off.

Both timeline tabs are buildings, as on Android: a New Yorker already lives in a building, so
Home is SF Symbols' `building`, one block, and Neighbors is `building.2`, a block of blocks.

Lists and followed hashtags already have their own place on iOS (Home's feed switcher on a
phone, sidebar sections on an iPad), so the Android fork's move of them onto the search screen
has nothing to port. Settings is already in the profile tab's menu, which is where the Android
fork had to move it to.

Not ported yet: Android's "Opening tab" setting. It needs a row in upstream's settings screen,
which is a bigger edit than the rest of this put together.

### One account per install

This fork is locked to one server and one account, so the profile menu's rows for switching to
another logged-in account and "Add account" are gone. Pending registrations still show, since
that is how someone who signed up gets back to "confirm your email".

`AuthenticationObserver` and the multi-account support under it are untouched. Nothing navigates
to them, which keeps the delta to two removed lines rather than a rewrite of session handling.

### Push notifications

Mastodon servers deliver push as Web Push to an endpoint the app registers. Upstream registers
`https://app.joinmastodon.org/relay-to/...`, Mastodon gGmbH's relay, which turns them into APNs
notifications signed with *their* key for *their* bundle ID. It cannot deliver to
`nyc.masto.ios`.

`ForkConfig.pushRelayEndpoint` is where ours goes. Until masto.nyc runs a relay (upstream's
setup guide points at [toot-relay](https://github.com/DagAgren/toot-relay); it needs an APNs key
for this team) it is nil and upstream's endpoint stays in use, so subscribing succeeds and
notifications silently never arrive. That is the biggest functional gap between this and the
Android app, which uses UnifiedPush/FCM through upstream's own mechanism.

### Tests for all this

`MastodonTests/Fork/ForkTests.swift`, run by CI on a simulator, covers the ways an upstream merge
could undo the fork without breaking the build:

- the app group in Swift matches `ForkConfig`, which is what the entitlements say
- the built bundle is `nyc.masto.ios` with the display name Masto NYC
- the welcome screen's server is masto.nyc without any network request
- Neighbors is on the bottom bar, first, named, and the opening tab
- the welcome logo keeps upstream's 300x77pt proportions, which the layout depends on

CI also checks the built app's own `Info.plist` and every extension's bundle ID, not just the
sources. Upstream's `MastodonTests` call live servers and are not run.

Not covered by anything automated: the welcome flow end to end, and universal links, both of
which need a signed build on a device.

## Releasing

Main deploys itself. Every merge builds, signs and uploads to TestFlight through
`deploy-main.yml`, so internal testers get what main says without anyone tagging anything.
Shipping to the App Store is promoting one of those builds with `promote-app-store.yml`, so the
App Store only ever gets something testers have run.

The release lanes are in `fork/fastlane/`, not upstream's `fastlane/`, so upstream's Fastfile,
Appfile and Matchfile stay theirs. Signing is fastlane match, as upstream does it, against our
own private certificates repository.

### Versioning

`CFBundleVersion`, the build number, is the number of commits on main. It only goes up, and the
same commit always gives the same number, which is what App Store Connect needs.
`CFBundleShortVersionString` is the last `vX.Y.Z` tag without the `v` (0.1.0 before the first
tag). Tags are exactly `vX.Y.Z`, the same rule as the Android fork; the two apps can share
version numbers.

Both are passed to xcodebuild on the command line, which beats every target's own settings.
`AppVersion.xcconfig` keeps upstream's `MARKETING_VERSION` on purpose: upstream bumps it every
release, so owning it would mean a conflict every time, and leaving it alone keeps it an accurate
record of which upstream release we are on.

The archive is checked before upload: bundle ID, display name, version and build number are read
out of the built `.ipa`, and the lane fails if any is not what was asked for. After upload the
lane reads TestFlight back and fails unless that build is there; fastlane's exit code has lied on
the Play side of this project before.

### Promoting

`promote-app-store.yml` takes a build number, the version it was built as and the release notes,
checks the build is processed and valid, submits it for review, and then reads the version back
from App Store Connect: the build attached, the en-US "What's New" containing the notes' first
line. Notes are an input rather than a committed file, because committing them would push to
main and upload a new build in place of the one you meant to promote. `dry_run` stops after
checking the build.

## Artwork

Upstream's license notice asks a redistributed fork to use its own name and icon, so the
trademarked marks had to go. Identity artwork is Five Borough Fedi Project's: the yellow
elephant with the green Liberty crown, the same mark as the Android app.

- `AppIcon.icon` (Icon Composer) has one layer, `Assets/masto-nyc-mark.png`, on a white fill.
  Upstream's `mastodon-logo-white.svg` and `Icon-Dark-1024x1024.png` stay in the folder,
  unreferenced, per the no-deletions rule.
- The Open In action extension's icon is the same mark flattened on white, under upstream's
  filename.
- The welcome screen's Mastodon wordmark is replaced by the mark with "Masto NYC" set beside it
  in Inter ExtraBold, white with a dark outline so it reads over the sky in the illustration.

All three come from `tools/artwork/5bfp-mark.png` through `tools/artwork/app_icon.py` and
`tools/artwork/welcome_logo.py` (Pillow).

Still upstream's: the welcome screen's illustration (the elephants on the hill, the paper
plane). They are background art rather than identity marks, so not license-blocking, but they
are recognisably Mastodon's mascot and the most visible thing left. Same as Android.

The App Store listing's screenshots and icon are set in App Store Connect by hand; nothing here
uploads them.

## Server-side pieces

`deploy/` holds what belongs on masto.nyc: an `apple-app-site-association` served by a Cloudflare
Worker, without which the `applinks:masto.nyc` entitlement does nothing. Its route is that one
path only, so it cannot swallow Mastodon's other `/.well-known/` endpoints or the Android fork's
`assetlinks.json` Worker. [deploy/README.md](deploy/README.md) has the details.

## Toolchain

- Xcode as upstream requires (their `Documentation/Setup.md`). CI uses the newest Xcode on the
  runner unless the `XCODE_VERSION` repository variable pins one.
- Ruby from `.ruby-version` and `bundle install` for fastlane.
- Python 3 for `tools/`, and Pillow for `tools/artwork/` only.

A simulator build needs no Apple account:

```bash
xcodebuild build -project Mastodon.xcodeproj -scheme Mastodon \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## Known gaps

**Push notifications** don't arrive until there is a relay; see [above](#push-notifications).

**The `mastodon://` URL scheme** is still registered, because upstream's Open In extension and
OAuth callback use it. If the official app is installed too, iOS picks one of the two for
`mastodon://` links. Login is unaffected, since `ASWebAuthenticationSession` catches its own
callback. Changing it means editing the scheme in the API service, the Open In extension and
`Info.plist`, for a case that only matters with both apps installed.

**Translations.** The fork's new strings ("Neighbors", the OAuth client name) are English in
every language, and upstream's translated strings still say "Mastodon" in prose, as on Android.
Overriding them means editing Crowdin-managed string catalogs, which is the merge pain this
structure exists to avoid. The app name itself is set in `Info.plist` with no localized
override, so it is Masto NYC everywhere.

**Crash reports.** The Android fork reads Play's crash data with `tools/play-crashes.py`. The
App Store Connect equivalent (Xcode Organizer, or the `diagnosticReports` API) is not wired up.
The dSYMs from every TestFlight build are kept as workflow artifacts so crashes can be
symbolicated when it is.

**Nothing here has been built yet.** The fork was put together on Linux, where Xcode does not
run. `tools/ci/check-delta.sh`, `tools/fork_identity.py` and the measured merges were run; the
Swift edits, `ForkTests` and every macOS workflow will be exercised for the first time by CI.

Donation prompts are already inert, since upstream only shows them to `mastodon.social` and
`mastodon.online` accounts.
