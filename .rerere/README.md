# Recorded conflict resolutions

`git rerere`'s cache, committed so a conflict resolved once is replayed for free on every later
upstream sync. The sync workflow copies this directory into `.git/rr-cache` before merging and
copies new resolutions back afterwards. See docs/FORK_SYNC.md.

Conflicts in `project.pbxproj`, the `Info.plist`s and the `.entitlements` files are not recorded
here; the sync settles those with `tools/fork_identity.py`.
