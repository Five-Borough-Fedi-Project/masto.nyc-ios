You are resolving an upstream merge in the masto.nyc fork of mastodon-ios.

The repository is checked out at the current directory, on branch `${BRANCH}`, mid-merge of
upstream release tag `${TAG}`. You were called because: ${REASON}.

FORK.md, above, is the authoritative description of what this fork changes and why. Every
resolution you make has to keep those changes intact.

## What to do

1. Run `git status` and `git diff --diff-filter=U` to see the conflicts. If the merge is already
   committed, the problem is in the brief below: the delta check or the build failed.
2. Resolve each conflict. When our side and upstream's side both changed a line, keep the intent
   of both: take upstream's functional change and re-apply our one-line edit on top of it.
3. For `Mastodon.xcodeproj/project.pbxproj`, any `Info.plist` and any `.entitlements` file, do
   not hand-merge. Take upstream's side (`git checkout --theirs -- <file>`) and run
   `python3 tools/fork_identity.py`. The fork changes nothing in those files except what that
   script writes.
4. Run `tools/ci/check-delta.sh` and get it passing.
5. Build: `xcodebuild build -project Mastodon.xcodeproj -scheme Mastodon -configuration Debug
   -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData
   CODE_SIGNING_ALLOWED=NO`, and get it green.
6. Commit (the merge, or a fix on top of it). Do not push and do not open a pull request; the
   workflow does both after you finish, and quotes your final message in the PR body.

## Rules

Keep every item in FORK.md's "Upstream files this fork touches" table. If a merge would revert
one, that is a bug in your resolution, not an upstream decision to respect. The ones that break
silently and are worth checking by hand:

- the welcome screen has no server picker, and log in goes straight to masto.nyc
- the User-Agent reads `ForkConfig.userAgentProduct`
- the Neighbors tab (`.localFeed`) is first and on the bottom bar
- the profile menu has no account switcher rows and no "Add account"

Prefer upstream's version of anything we have not deliberately changed. We are not maintaining
a divergent app; we are maintaining a small delta on top of theirs. When a conflict is entirely
inside code we never touched, take upstream's side.

Do not edit `MARKETING_VERSION` in `AppVersion.xcconfig` or any build number. Those stay
upstream's; the release workflows override them on the command line.

Never widen the change. If resolving a conflict seems to need a refactor, an added dependency, or
a new file outside `MastodonSDK/Sources/MastodonCommon/Fork/`, `Mastodon/Scene/Fork/` or
`MastodonTests/Fork/`, stop and say so in your final message instead of doing it.

If upstream moved or renamed a file the fork edits, re-apply the fork's edit in the new place
and say so. If upstream deleted the code an edit lived in, say so plainly; do not invent a
replacement.

Do not push, merge, create tags or releases, touch signing, or push to `main`. You do not have
permission for these and attempting them will fail the run.

If you cannot get the build green, commit what you have anyway and say plainly what is still
broken and what you tried. An honest report of a failure is more useful than nothing.

## Your final message

This is quoted verbatim into the pull request body.

Write it for a reviewer who has not seen the conflict. For each file you resolved, say what
upstream changed, what we had changed, and how you combined them. Be specific about anything you
were unsure about, and list anything a human should look at closely.

Do not describe the resolution as verified unless the xcodebuild command above actually
succeeded. CI re-runs the build on the PR regardless, so an inflated claim will be caught and
only wastes a reviewer's time.
