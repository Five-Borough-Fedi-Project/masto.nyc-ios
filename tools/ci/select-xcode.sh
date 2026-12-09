#!/usr/bin/env bash
# Selects Xcode on a GitHub macOS runner. XCODE_VERSION (a repository variable) pins one, e.g.
# 27.1; otherwise the newest installed Xcode wins. Upstream's own CI names an exact Xcode on a
# runner label only their organisation has, so following it by hand would mean editing a
# workflow every time they bump it.
set -euo pipefail
if [ -n "${XCODE_VERSION:-}" ]; then
  APP="/Applications/Xcode_${XCODE_VERSION}.app"
  [ -d "$APP" ] || { echo "::error::$APP is not installed on this runner. Installed:"; ls -d /Applications/Xcode*.app; exit 1; }
else
  APP=$(ls -d /Applications/Xcode_*.app | sort -V | tail -1)
fi
sudo xcode-select -switch "$APP"
xcodebuild -version
