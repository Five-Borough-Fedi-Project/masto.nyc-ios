# Setting up the pipelines

What has to be done by hand before the automation can run. Most of it mirrors
masto.nyc-android's SETUP.md. Anything shared between the two repositories (the GitHub App, the
DeepSeek key, Cloudflare, the Apple team) is set up once for the whole organization, so a third
repository would need only steps 0, 3 and 4.

## 0. Make `main` the default branch

This repository's history is upstream's, which develops on `develop`. Ours is `main`: every
workflow here targets it. Create `main` from the branch this fork was assembled on, make it the
default branch in Settings → General, and delete nothing else.

## 1. GitHub App

The sync needs a token whose events trigger other workflows, which `GITHUB_TOKEN`'s do not, or
the sync PR would never run CI. The `masto-nyc-sync` GitHub App (App ID 4618954) made for the
Android repository does the job for both.

Install it on **All repositories** of the organization, not on selected ones (org Settings →
GitHub Apps → `masto-nyc-sync` → Configure → Repository access). Then any repository the
organization adds later is already covered. It needs Contents, Pull requests, Issues and
Workflows read/write. Workflows matters because an upstream merge can change files under
`.github/workflows/`, and GitHub refuses that push from an app without it.

The app's ID and key are organization secrets and variables, below, not per-repository ones.

## 2. Secrets and variables: organization first

Everything that is the same for every masto.nyc repository lives at the organization level: org
Settings → Secrets and variables → Actions. Workflows read `secrets.X` and `vars.X` the same way
whichever level a value is set at, so nothing in the workflows changes. Set each one's repository
access to **All repositories** so a new repository picks it up with no further steps.

A repository-level value of the same name wins over the organization's. So once the organization
has a value, delete the repository's copy (the Android repository has repository-level copies of
the sync and LLM values). Otherwise rotating the organization's value silently changes nothing for
that repository.

Organization secrets and variables reach **private** repositories only on a paid GitHub plan
(Team or Enterprise). On GitHub Free they only reach public ones. This repository is private, so
on Free either make it public or keep repository-level copies here.

### Organization level, shared by every repository

| Name | Kind | Notes |
| --- | --- | --- |
| `SYNC_APP_ID` | variable | `4618954` |
| `SYNC_APP_PRIVATE_KEY` | secret | A `.pem` from the app's Credentials page, including the BEGIN and END lines |
| `LLM_API_KEY` | secret | DeepSeek API key, read only by the agent steps |
| `LLM_BASE_URL` | variable | Optional, default `https://api.deepseek.com` |
| `DSH_VERSION` | variable | Optional, default `0.1.0-rc.6`. Pin; dsh is pre-1.0 |
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | secret | For the `.well-known` Workers on masto.nyc |
| `APPLE_TEAM_ID` | variable | The 10-character team ID. One team signs every Apple app the project ships |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY` | secret | App Store Connect API key, step 5. One key covers every app in the team. `ASC_KEY` is the `.p8` contents |
| `ASC_KEY_IS_BASE64` | variable | Optional, `true` if `ASC_KEY` was stored base64-encoded |
| `MATCH_GIT_URL` | variable | The certificates repository, step 6. One repository can hold every app's profiles |
| `MATCH_PASSWORD`, `MATCH_SSH_PRIVATE_KEY` | secret | Its passphrase, and a deploy key that can read it |

### Repository level, this repository only

| Name | Kind | Notes |
| --- | --- | --- |
| `MACOS_RUNNER` | variable | Optional, default `macos-latest`. Runner label for every job that needs Xcode |
| `XCODE_VERSION` | variable | Optional, default the newest installed. e.g. `27.1`, if upstream needs a specific Xcode |

The Android repository's Play and keystore secrets (`KEYSTORE_FILE`, `KEYSTORE_PASSWORD`,
`GOOGLE_SERVICE_ACCOUNT_KEY`, `PLAY_APP_SIGNING_SHA256`) and variables (`PLAY_TRACK`,
`PLAY_RELEASE_STATUS`) are Android's own and stay at its repository level.

## 3. Repository settings

- Settings → General → Pull Requests: turn on **Allow auto-merge**.
- Create the `sync-failure` label, which the workflows put on issues they open (done for
  this repository).

## 4. Ruleset on `main`

Settings → Rules → Rulesets → New branch ruleset, targeting `main`: restrict deletions, block
force pushes, require a pull request, and require the `delta` and `build` checks from `CI`. This
is also what stops the App pushing to `main`, since its token can't be limited by branch.

Then test the sync the way the Android SETUP.md describes, from the Actions tab, before trusting
the cron: dispatch with the tag already merged (`2026.08`; expect "already an ancestor"), then
with `force` ticked (expect a PR and no agent), and run "Agent smoke test" once.

## 5. Apple: the app, its identifiers, and an API key

Needs an Apple Developer Program membership and someone with the Admin or App Manager role.

1. App Store Connect → Users and Access → Integrations → App Store Connect API → generate a key
   with the **App Manager** role. Store its Key ID, Issuer ID and the `.p8` contents as the three
   `ASC_*` secrets. Keep the `.p8`; Apple will not show it again.
2. Create the six App IDs and the App Store Connect record. With the key in your environment:

       cd fork
       APPLE_TEAM_ID=... ASC_KEY_ID=... ASC_ISSUER_ID=... ASC_KEY="$(cat AuthKey_XXXX.p8)" \
         bundle exec fastlane ios create_app_ids

   That creates `nyc.masto.ios` and its five extensions with App Groups enabled, plus Associated
   Domains, Push Notifications and SiriKit on the app. Depending on the fastlane version,
   `produce` may still want an Apple ID login for the developer portal and will ask for one.
3. In the developer portal, create the app group `group.nyc.masto.ios` and assign it to all six
   App IDs. `produce` can enable the capability but not choose the group.

## 6. Signing: match

Signing works the way upstream's does, with fastlane match and a private repository of encrypted
certificates and profiles, but ours.

1. Create an empty private repository, e.g. `masto.nyc-ios-match`. Add a deploy key with read
   access, and store its private half as `MATCH_SSH_PRIVATE_KEY`.
2. Once, from a Mac that can push to that repository:

       cd fork
       APPLE_TEAM_ID=... MATCH_GIT_URL=git@github.com:.../masto.nyc-ios-match.git \
       ASC_KEY_ID=... ASC_ISSUER_ID=... ASC_KEY="$(cat AuthKey_XXXX.p8)" \
         bundle exec fastlane ios certificates

   Choose the passphrase when asked and store it as `MATCH_PASSWORD`. This creates the
   distribution certificate and the `match AppStore nyc.masto.ios...` profiles that
   `project.pbxproj` names.

Run `certificates` again when the distribution certificate expires (yearly). The deploy only ever
reads the repository.

## 7. First TestFlight build

Actions → "Deploy main to TestFlight" → Run workflow with `dry_run` ticked. It builds, signs and
checks the archive's bundle ID, name, version and build number, and uploads nothing. When that is
green, run it without `dry_run`, or merge anything to `main`.

In App Store Connect → TestFlight, add an internal testing group and switch on automatic
distribution, so every build reaches testers once processed.

App Store Connect requires an export-compliance answer per build; `Info.plist` already declares
`ITSAppUsesNonExemptEncryption = false`, which answers it.

## 8. App Store

Before the first submission, App Store Connect needs the listing (name, subtitle, description,
keywords, screenshots), the age rating, the App Privacy questionnaire, and review notes with a
demo masto.nyc account the reviewer can log in with. The privacy policy URL is
`https://masto.nyc/privacy-policy`. Apple rejects social apps without a way to report and block
users and content; upstream's app has both, and masto.nyc's moderation is what makes them real,
so say so in the review notes.

Then: Actions → "Promote a build to the App Store", with the build number TestFlight shows, the
version it was built as, and the notes. Tick `dry_run` the first time.

## 9. Universal links

Actions → "Deploy apple-app-site-association" → Run workflow. It needs `APPLE_TEAM_ID` and the
Cloudflare secrets, and deploys its own Worker on exactly
`masto.nyc/.well-known/apple-app-site-association`, beside the Android repository's
`assetlinks.json` Worker. See [deploy/README.md](deploy/README.md).

## 10. Push notifications (not done)

See FORK.md "Push notifications". It needs an APNs key for this team, a relay deployed somewhere
masto.nyc's server can reach, and its URL in `ForkConfig.pushRelayEndpoint`.
