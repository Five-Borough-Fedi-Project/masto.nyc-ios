#!/usr/bin/env python3
"""Apply the masto.nyc fork's app identity to upstream's project files.

The identity is everything Apple keys an app on: bundle identifiers, the app group, associated
domains, the display name, and the match profile names derived from the bundle IDs. Upstream
spells those out literally in project.pbxproj, the .entitlements files and the Info.plists, and
target-level build settings beat any xcconfig, so they cannot be overridden from a file of our
own the way fork.gradle does it on Android. They have to be edited in place.

What this script buys is that the edit is mechanical. It is idempotent, so:

  tools/fork_identity.py           rewrite the files (safe to re-run any time)
  tools/fork_identity.py --check   exit 1 and list what is missing, change nothing

CI runs --check, so an upstream merge that quietly brings back `org.joinmastodon.app` fails the
build. The sync workflow uses it to settle conflicts in these files without an agent: take
upstream's side of the file, re-run this script, done. See FORK.md "App identity".

DEVELOPMENT_TEAM is deliberately not here. It is the same for every target, so the release
workflows pass it on the xcodebuild command line from the APPLE_TEAM_ID variable, and the repo
never has to carry it.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

UPSTREAM_BUNDLE_ID = "org.joinmastodon.app"
BUNDLE_ID = "nyc.masto.ios"
APP_GROUP = "group." + BUNDLE_ID
DISPLAY_NAME = "Masto NYC"
DOMAIN = "masto.nyc"

ENTITLEMENTS = [
    "Mastodon/Mastodon.entitlements",
    "MastodonIntent/MastodonIntent.entitlements",
    "NotificationService/NotificationService.entitlements",
    "OpenInActionExtension/OpenInActionExtension.entitlements",
    "ShareActionExtension/ShareActionExtension.entitlements",
    "WidgetExtension/WidgetExtension.entitlements",
]


def rule_replace(old, new):
    def apply(text):
        return text.replace(old, new)
    return apply


def rule_sub(pattern, repl, flags=0):
    rx = re.compile(pattern, flags)
    def apply(text):
        return rx.sub(repl, text)
    return apply


def ensure_display_name(text):
    """Give the app a CFBundleDisplayName. Upstream has none and falls back to PRODUCT_NAME,
    which is the target name, Mastodon. Renaming the target instead would rewrite half the
    project file and every scheme."""
    key = "<key>CFBundleDisplayName</key>"
    if key in text:
        return re.sub(key + r"\s*<string>[^<]*</string>",
                      key + "\n\t<string>" + DISPLAY_NAME + "</string>", text)
    return text.replace("<dict>\n", "<dict>\n\t" + key + "\n\t<string>" + DISPLAY_NAME + "</string>\n", 1)


def associated_domains(text):
    """Universal links for masto.nyc only. mastodon.social and mastodon.online are upstream's,
    and claiming them would only make this app fight the official one for their links."""
    return re.sub(
        r"(<key>com\.apple\.developer\.associated-domains</key>\s*<array>)(.*?)(</array>)",
        lambda m: m.group(1) + "\n\t\t<string>applinks:" + DOMAIN + "</string>\n\t" + m.group(3),
        text, count=1, flags=re.S)


RULES = {
    "Mastodon.xcodeproj/project.pbxproj": [
        # Bundle IDs of the app and its five extensions, and with them the
        # "match AppStore <bundle id>" provisioning profile names. Test bundles are
        # org.joinmastodon.MastodonTests and stay upstream's; nothing ships them.
        rule_replace(UPSTREAM_BUNDLE_ID, BUNDLE_ID),
        rule_replace('INFOPLIST_KEY_CFBundleDisplayName = "Open using Mastodon";',
                     'INFOPLIST_KEY_CFBundleDisplayName = "Open using ' + DISPLAY_NAME + '";'),
    ],
    "Mastodon/Info.plist": [
        # CFBundleURLName only. The home screen quick action types further down
        # (org.joinmastodon.app.new-post, .search) are matched by string in Swift and are not
        # an identity Apple checks, so they stay upstream's.
        rule_sub(r"(<key>CFBundleURLName</key>\s*<string>)" + re.escape(UPSTREAM_BUNDLE_ID) + "(</string>)",
                 r"\g<1>" + BUNDLE_ID + r"\g<2>"),
        ensure_display_name,
    ],
    "ShareActionExtension/Info.plist": [
        ensure_display_name,
    ],
    "Mastodon/Mastodon.entitlements": [associated_domains],
}
for path in ENTITLEMENTS:
    RULES.setdefault(path, []).append(rule_replace("group." + UPSTREAM_BUNDLE_ID, APP_GROUP))


# What --check looks for after applying, beyond "applying changes nothing". A rule that
# silently stops matching (upstream renames a key) would otherwise pass as "no changes".
MUST_CONTAIN = {
    "Mastodon.xcodeproj/project.pbxproj": ["PRODUCT_BUNDLE_IDENTIFIER = " + BUNDLE_ID + ";"],
    "Mastodon/Info.plist": ["<string>" + DISPLAY_NAME + "</string>", "<string>" + BUNDLE_ID + "</string>"],
    "Mastodon/Mastodon.entitlements": ["applinks:" + DOMAIN, APP_GROUP],
}
MUST_NOT_CONTAIN = {path: [UPSTREAM_BUNDLE_ID] for path in RULES if path != "Mastodon/Info.plist"}
MUST_NOT_CONTAIN["Mastodon/Info.plist"] = ["<string>" + UPSTREAM_BUNDLE_ID + "</string>"]
MUST_NOT_CONTAIN["Mastodon/Mastodon.entitlements"] += ["applinks:mastodon.social", "applinks:mastodon.online"]


def main(argv):
    check = "--check" in argv
    problems = []
    for rel, rules in RULES.items():
        path = ROOT / rel
        if not path.exists():
            problems.append(f"{rel}: missing (did upstream move it? update tools/fork_identity.py)")
            continue
        before = path.read_text()
        after = before
        for rule in rules:
            after = rule(after)
        for needle in MUST_CONTAIN.get(rel, []):
            if needle not in after:
                problems.append(f"{rel}: expected '{needle}' after applying the identity; a rule no longer matches")
        for needle in MUST_NOT_CONTAIN.get(rel, []):
            if needle in after:
                problems.append(f"{rel}: still contains '{needle}' after applying the identity")
        if after != before:
            if check:
                problems.append(f"{rel}: not on the fork's identity; run tools/fork_identity.py")
            else:
                path.write_text(after)
                print(f"updated {rel}")
    for p in problems:
        print(("::error::" if check else "") + p)
    if problems:
        return 1
    if check:
        print("app identity intact: " + BUNDLE_ID + ", " + APP_GROUP + ", " + DISPLAY_NAME)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
