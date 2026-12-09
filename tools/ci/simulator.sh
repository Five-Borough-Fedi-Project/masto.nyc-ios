#!/usr/bin/env bash
# Prints an xcodebuild -destination for the newest available iPhone simulator. Upstream's lanes
# hardcode a device name ("iPhone 18 Pro"), which breaks whenever a runner image ships a
# different set of simulators.
set -euo pipefail
xcrun simctl list devices available -j | python3 -c '
import json, sys, re
data = json.load(sys.stdin)["devices"]
best = None
for runtime, devices in data.items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if not m:
        continue
    ver = (int(m.group(1)), int(m.group(2)))
    for d in devices:
        if d["name"].startswith("iPhone") and (best is None or ver > best[0]):
            best = (ver, d["udid"], d["name"])
if not best:
    sys.exit("no available iPhone simulator")
print(f"id={best[1]}")
print(f"chose {best[2]} on iOS {best[0][0]}.{best[0][1]}", file=sys.stderr)
'
