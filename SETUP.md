# Setting up the pipelines

What has to be done by hand before the automation can run. Most of it mirrors
masto.nyc-android's SETUP.md; where the same thing already exists for the Android repository
(the GitHub App, the DeepSeek key, Cloudflare), reuse it.

## 0. Make `main` the default branch

This repository's history is upstream's, which develops on `develop`. Ours is `main`: every
workflow here targets it. Create `main` from the branch this fork was assembled on, make it the
default branch in Settings → General, and delete nothing else.

## 1. GitHub App

The sync needs a token whose events trigger other workflows, which `GITHUB_TOKEN`'s do not, or
the sync PR would never run CI. The `masto-nyc-sync` GitHub App made for the Android repository
does the job: Settings of the app → Install App → add `masto.nyc-ios`. It needs Contents,
Pull requests and Issues read/write.

- Repository variable `SYNC_APP_ID` = the App ID
- Repository secret `SYNC_APP_PRIVATE_KEY` = the `.pem`, including the BEGIN and END lines

## 2. Secrets and variables

| Secret | Used by | Notes |
| --- | --- | --- |
| `SYNC_APP_PRIVATE_KEY` | sync, repair | Step 1 |
| `LLM_API_KEY` | agent steps only | DeepSeek API key. Never exposed to CI |
| `MATCH_PASSWORD` | deploy | Encrypts the match repository, step 6 |
| `MATCH_SSH_PRIVATE_KEY` | deploy | Deploy key with read access to the match repository |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY` | deploy, promote | App Store Connect API key, step 5. `ASC_KEY` is the `.p8` contents |
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | deploy-aasa | Same as the Android repository's |

| Variable | Default | Notes |
| --- | --- | --- |
| `SYNC_APP_ID` | none, required | Step 1 |
| `APPLE_TEAM_ID` | none, required to release | The 10-character team ID that signs the app |
| `MATCH_GIT_URL` | none, required to release | e.g. `git@github.com:Five-Borough-Fedi-Project/masto.nyc-ios-match.git` |
| `ASC_KEY_IS_BASE64` | `false` | `true` if `ASC_KEY` was stored base64-encoded |
| `MACOS_RUNNER` | `macos-latest` | Runner label for every job that needs Xcode |
| `XCODE_VERSION` | newest installed | e.g. `27.1`, if upstream needs a specific Xcode |
| `DSH_VERSION` | `0.1.0-rc.6` | Pin; dsh is pre-1.0 |
| `LLM_BASE_URL` | `https://api.deepseek.com` | Inference vendor |

## 3. Repository settings

- Settings → General → Pull Requests: turn on **Allow auto-merge**.
- Create the `sync-failure` label, which the workflows put on issues they open.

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
