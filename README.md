# Masto NYC for iOS

[![CI](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/ci-fork.yml/badge.svg)](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/ci-fork.yml)
[![Sync upstream](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/sync-upstream.yml/badge.svg)](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/sync-upstream.yml)
[![Deploy main to TestFlight](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/deploy-main.yml/badge.svg)](https://github.com/Five-Borough-Fedi-Project/masto.nyc-ios/actions/workflows/deploy-main.yml)

A fork of the [official Mastodon iOS app](https://github.com/mastodon/mastodon-ios), rebranded for [masto.nyc](https://masto.nyc) and locked to that server: no server picker, signup and login go straight to masto.nyc. The iOS sibling of [masto.nyc-android](https://github.com/Five-Borough-Fedi-Project/masto.nyc-android). Not affiliated with or endorsed by the Mastodon non-profit.

## What's different from upstream

- Signup and login only work with masto.nyc. The server picker and catalog are gone.
- The local timeline is its own tab, Neighbors, and the app opens on it.
- One account per install.
- Branded as Masto NYC, with Five Borough Fedi Project artwork for the app icon and welcome screen.
- The bundle ID is `nyc.masto.ios`, so it installs alongside the official app.

[FORK.md](./FORK.md) lists every changed file and the conventions that keep upstream merges cheap.

## Building

Xcode, as upstream's [setup guide](./Documentation/Setup.md) describes. For the simulator, no Apple account is needed:

```shell
xcodebuild build -project Mastodon.xcodeproj -scheme Mastodon \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

## Releasing

Every merge to `main` builds and uploads to TestFlight automatically. Shipping to the App Store is promoting one of those builds, via the "Promote a build to the App Store" workflow. See [FORK.md](./FORK.md#releasing) for how versioning and release notes work, and [SETUP.md](./SETUP.md) for the one-time setup.

## Contributing

Bug reports and pull requests for fork-specific things are welcome here. Anything that isn't masto.nyc-specific is better sent to [mastodon/mastodon-ios](https://github.com/mastodon/mastodon-ios), where everyone benefits and it'll reach this fork on the next merge.

Translations come from upstream via Crowdin. Please don't send pull requests that change the string catalogs.

## License

[GPL-3](./LICENSE). The Mastodon name and logo are trademarks of the Mastodon non-profit; this fork's name and artwork are Five Borough Fedi Project's. See [FORK.md](./FORK.md#artwork) for what's still upstream's.
