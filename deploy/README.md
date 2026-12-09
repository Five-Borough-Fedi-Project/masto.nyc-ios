# Server-side pieces

What belongs on the masto.nyc side rather than in the app.

## apple-app-site-association

Without it iOS cannot verify the app's claim on `https://masto.nyc/...`, and the
`applinks:masto.nyc` entitlement quietly does nothing: links keep opening in Safari.

`cloudflare/` is a Worker that serves it, deployed by `.github/workflows/deploy-aasa.yml`. Two
details matter:

- The route is exactly `masto.nyc/.well-known/apple-app-site-association`. Widening it to
  `/.well-known/*` would swallow Mastodon's webfinger, nodeinfo and host-meta endpoints, and the
  Android fork's `assetlinks.json` Worker, and break federation.
- The app ID is `<APPLE_TEAM_ID>.nyc.masto.ios`, generated at deploy time from the repository
  variable and `tools/fork_identity.py`. It is never committed, so the file cannot drift from
  the team that signs the app.

The paths claimed are the ones a Mastodon post, profile or hashtag lives at. Everything under
`/auth`, `/oauth`, `/settings`, `/admin` and `/api` is excluded first: OAuth in particular must
open in the web authentication session, not bounce into the app that started it.

Apple caches this file on its CDN and devices fetch it from there, not from masto.nyc, at install
time and roughly weekly after. A fix can take a day to reach phones. To see what Apple has:

    curl -s https://app-site-association.cdn-apple.com/a/v1/masto.nyc
