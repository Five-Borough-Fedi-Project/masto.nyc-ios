# Upstream sync pipeline

Every Monday a workflow merges the newest upstream release tag into our delta, builds it, and
opens a PR. When the merge is clean, no AI runs and nothing is spent. When it conflicts, recorded
resolutions and the identity script get the first go, and only what they leave reaches a DeepSeek
Harness agent, which resolves it and explains itself in the PR body. CI rebuilds from scratch
either way, so nothing merges on an agent's say-so.

This is the same pipeline as masto.nyc-android's, and the reasoning there carries over. What is
different on iOS is noted below.

## Why this merges instead of rebasing

Our delta sits on a history full of upstream merge commits, which a rebase would flatten or stop
on. Release tags here point at commits on `main`, and rebasing `main` weekly would orphan them.
Merging gets the same result with neither problem, and `git rerere` works with merges, so a
conflict resolved once still replays for free next week. The tradeoff is a messier graph.

## What gets merged

Upstream tags every TestFlight build (`2026.09-8294`, older ones `build-355`) as well as each
release (`2026.08`). Only release tags, matching `^[0-9]{4}\.[0-9]{2}$`, are merged: a build tag
is whatever `develop` held that day. Upstream's tags are fetched into the runner only and never
pushed here, because `deploy-main.yml` names builds after our `vX.Y.Z` tags.

## What runs, and when

`pick` (Linux) finds the newest upstream release tag, checks whether it is already an ancestor
of `main`, and stops if it is. A quiet week costs seconds of Linux time, not a macOS runner.

`sync` (macOS) merges the tag into a branch cut from `main`. Then, in order, each step only for
what the one before it left:

1. **rerere** replays any resolution recorded in `.rerere/`.
2. **The identity script.** A conflict in `project.pbxproj`, an `Info.plist` or an
   `.entitlements` file is settled by taking upstream's file and re-running
   `tools/fork_identity.py`. This is safe because the fork changes nothing in those files except
   what that script writes (FORK.md makes that a rule). It is the conflict the project file is
   most likely to have, measured at one release in eleven, and it costs nothing.
3. **The delta check and the build.** `tools/ci/check-delta.sh`, then an unsigned simulator
   build. A clean merge that silently reverts part of the delta fails here, not in review.
4. **The agent**, with a brief of the conflicted files and upstream's commits to each, or the
   delta check's or build's errors. Its output must leave no conflict markers and pass the delta
   check, or no PR is opened.

Then the branch is pushed, a PR opened, and auto-merge enabled. If anything stops short of a PR,
an issue is opened; a failure in `pick` itself opens one too, so a broken cron is never mistaken
for a quiet week.

`ci-fork.yml` runs on every PR and is the merge gate. `sync-repair.yml` hands a CI failure on a
`sync/*` branch back to the agent, at most twice, and then asks for a human.

## Where the containment actually is

Not in the sandbox setting. The agent runs on a throwaway runner with a GitHub App token minted
for that run, expiring in an hour, that cannot push to `main` (the ruleset), merge, or create
releases. The match password, certificates and App Store Connect key are not present in that job
at all; they exist only in the release workflows, which no agent touches.

Recorded resolutions live in `.rerere/` in the repo rather than in `actions/cache`, because GitHub
deletes cache entries not used for seven days and the cron is weekly.

## Cost

The routine path spends no tokens and, for a quiet week, almost no macOS time. A real sync uses a
macOS runner for the build, roughly 15 to 30 minutes, which on GitHub-hosted runners is billed at
ten times the Linux rate on private repositories (public repositories are free). Point
`MACOS_RUNNER` at a self-hosted Mac to change that.

## Known gaps

The same as the Android pipeline's, since it is the same harness: `dsh` is a developer preview
with no documented model pin or turn budget, so the agent step is bounded by `timeout-minutes`
and `agent-smoke-test.yml` reports which model actually answered. Pin `DSH_VERSION` and re-run the
smoke test after bumping it.

The agent needs a Mac to build, so the agent step runs on the macOS runner too, and a long
resolution costs macOS minutes rather than Linux ones.
