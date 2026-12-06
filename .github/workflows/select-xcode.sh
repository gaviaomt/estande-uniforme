#!/bin/bash
# Point this job at the newest Xcode installed on the runner.
set -euo pipefail

shopt -s nullglob
apps=(/Applications/Xcode*.app)
if [ "${#apps[@]}" -eq 0 ]; then
  echo "No Xcode.app found under /Applications" >&2
  exit 1
fi

best_ver=""
best_app=""
for app in "${apps[@]}"; do
  ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null || true)"
  if [ -z "$ver" ]; then
    echo "Skipping $app (no CFBundleShortVersionString)"
    continue
  fi
  echo "Found Xcode $ver at $app"
  if [ -z "$best_ver" ] || [ "$(printf '%s\n%s\n' "$best_ver" "$ver" | sort -V | tail -1)" = "$ver" ]; then
    best_ver="$ver"
    best_app="$app"
  fi
done

if [ -z "$best_app" ]; then
  echo "Could not read an Xcode version" >&2
  exit 1
fi

echo "Selecting Xcode $best_ver ($best_app)"
sudo xcode-select -s "$best_app/Contents/Developer"
sudo xcodebuild -license accept || true
echo "----- xcodebuild -version -----"
xcodebuild -version
echo "----- xcodebuild -showsdks -----"
xcodebuild -showsdks
