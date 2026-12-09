#!/usr/bin/env bash
# Cheap checks for the specific ways an upstream merge can quietly undo this fork. Runs on Linux
# in seconds, before anything pays for a macOS runner. See FORK.md "Upstream files this fork
# touches"; every row there with a one-line edit has a line here.
set -euo pipefail
cd "$(dirname "$0")/../.."
fail=0
check() {
  if ! grep -qF -- "$2" "$1"; then
    echo "::error file=$1::expected to find '$2' - an upstream merge may have reverted the fork's delta"
    fail=1
  fi
}
absent() {
  if grep -nF -- "$2" "$1"; then
    echo "::error file=$1::found '$2' - an upstream merge may have brought it back"
    fail=1
  fi
}
L="Mastodon/In Progress New Layout and Datamodel"

check MastodonSDK/Sources/MastodonCommon/Fork/ForkConfig.swift 'instanceDomain = "masto.nyc"'
check MastodonSDK/Sources/MastodonCommon/AppName.swift 'ForkConfig.appGroupID'
check MastodonSDK/Sources/MastodonCore/Service/API/APIService.swift 'ForkConfig.userAgentProduct'
check MastodonSDK/Sources/MastodonCore/Service/API/APIService+App.swift 'ForkConfig.oauthClientName'
check MastodonSDK/Sources/MastodonCore/Service/API/APIService+App.swift 'ForkConfig.oauthClientWebsite'
check MastodonSDK/Sources/MastodonCore/AppSecret.swift 'ForkConfig.pushRelayEndpoint'
check Mastodon/Scene/Onboarding/Privacy/PrivacyTableViewController.swift 'ForkConfig.privacyPolicyURL'
check "$L/Common Components/Views/Settings/AboutMastodonView.swift" 'ForkConfig.githubURL'
check Mastodon/Scene/Onboarding/Welcome/WelcomeViewModel.swift 'randomDefaultServer = .forkServer'
check Mastodon/Scene/Onboarding/Welcome/WelcomeViewModel.swift 'return .forkServer'
check Mastodon/Scene/Onboarding/Welcome/WelcomeViewController.swift 'logIn(on: .forkServer'
check Mastodon/Scene/Onboarding/Welcome/WelcomeViewController.swift 'pickOtherServerButton.isHidden = true'
check "$L/MastodonTabViewRouter.swift" 'ForkTabs.openingTab'
check "$L/MastodonTabViewRouter.swift" 'ForkTabs.isOnBottomBar'
check "$L/MastodonTabViewRouter.swift" 'return [isLocalTimelineAvailable ? .localFeed : nil, .home,'
check "$L/MastodonMainTabView.swift" 'ForkConfig.neighborsTabTitle'
check "$L/MastodonMainTabView.swift" 'ForkConfig.homeTabSymbol'
absent "$L/Profile/ProfileMainMenuView.swift" '                    addAccountButton'
absent "$L/Profile/ProfileMainMenuView.swift" '                    alternateAccountButtons'
check MastodonSDK/Sources/MastodonAsset/Assets.xcassets/Scene/Welcome/mastodon.logo.imageset/Contents.json 'masto-nyc-logo.png'
check AppIcon.icon/icon.json 'masto-nyc-mark.png'

# The User-Agent must never be upstream's, wherever a new HTTP client sets it.
if grep -rnE '"mastodon-ios/"' --include=*.swift Mastodon MastodonSDK/Sources NotificationService ShareActionExtension WidgetExtension MastodonIntent OpenInActionExtension; then
  echo "::error::a User-Agent of mastodon-ios/ is back - use ForkConfig.userAgentProduct"
  fail=1
fi

python3 tools/fork_identity.py --check || fail=1

# Build outputs were committed once on the Android side and broke a release.
if git ls-files | grep -E '(^|/)(build|DerivedData)/|\.xcarchive/|\.ipa$'; then
  echo "::error::build outputs are tracked in git"
  fail=1
fi
exit $fail
