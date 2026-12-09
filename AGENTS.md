# Conventions for agents working in this repo

Read `FORK.md` before changing anything. It describes what this fork changes and why, and most of
the rules below are consequences of it.

This is a fork of `mastodon/mastodon-ios` with a deliberately small delta, kept in step with its
Android sibling, `Five-Borough-Fedi-Project/masto.nyc-android`. The goal is that pulling upstream
stays cheap, so the guiding question for any change is not "is this good code" but "does this add
merge surface". Prefer new files in `MastodonSDK/Sources/MastodonCommon/Fork/`,
`Mastodon/Scene/Fork/` or `MastodonTests/Fork/` over edits to upstream files. When an upstream file
has to change, keep the edit to a line or two that reads a value from `ForkConfig`.

Never hand-edit `project.pbxproj`, an `Info.plist` or an `.entitlements` file. Identity changes go
through `tools/fork_identity.py`; anything else that seems to need those files needs another
design. Never add a source file somewhere that needs a project file entry.

Don't delete upstream files, even unreachable ones. Deleting a file upstream still maintains turns
every future change to it into a modify/delete conflict.

Don't touch `MARKETING_VERSION` in `AppVersion.xcconfig`, `CURRENT_PROJECT_VERSION`, or
`DEVELOPMENT_TEAM` in the project. They stay upstream's on purpose; the release lane overrides them
on the xcodebuild command line.

Mark non-obvious edits to upstream files with a `// masto.nyc fork:` comment.

Release tags are exactly `vX.Y.Z`. Never push upstream's tags (`YYYY.MM`, `YYYY.MM-NNNN`,
`build-NNN`) to this repository.

## What you can't do

Agents in this repo cannot merge pull requests, create tags or releases, push to `main`, or touch
signing (the match repository, certificates, the App Store Connect key). Those only exist in the
release workflows. If a task seems to require one of these, say so rather than attempting it.

## Verifying your own work

`tools/ci/check-delta.sh` is the minimum bar, and runs anywhere. On a Mac, so is

    xcodebuild build -project Mastodon.xcodeproj -scheme Mastodon \
      -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO

CI re-runs both from clean, runs `ForkTests` on a simulator, and checks the built app is
`nyc.masto.ios` / Masto NYC. Claiming a build passed when it didn't only wastes a reviewer's time,
since CI re-derives it anyway.
