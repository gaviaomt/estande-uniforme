#!/bin/bash
# Boot an iPhone 17 Pro Max (or the closest iPhone), install the app, and
# screenshot each screen that does not need the camera.
set -euo pipefail

UDID="$(python3 .github/workflows/pick-simulator.py)"
if [ -z "$UDID" ]; then
  echo "No iOS Simulator is installed. Skipping screenshots."
  exit 0
fi
echo "Using simulator $UDID"

xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl ui "$UDID" appearance light || true
xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --batteryState charged \
  --batteryLevel 100 \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 || true

if ! command -v xcpretty >/dev/null 2>&1; then
  gem install xcpretty --no-document || sudo gem install xcpretty --no-document
fi

set -o pipefail
xcodebuild \
  -project EstandeUniforme.xcodeproj \
  -scheme EstandeUniforme \
  -destination "platform=iOS Simulator,id=${UDID},arch=arm64" \
  -configuration Debug \
  -derivedDataPath DerivedData \
  build \
  | tee xcodebuild-screenshots.log \
  | xcpretty

APP="DerivedData/Build/Products/Debug-iphonesimulator/EstandeUniforme.app"
if [ ! -d "$APP" ]; then
  echo "App bundle not found at $APP" >&2
  find DerivedData -name 'EstandeUniforme.app' -type d >&2 || true
  exit 1
fi

xcrun simctl install "$UDID" "$APP"

mkdir -p screenshots
BUNDLE="app.estandeuniforme.campo"

capturar() {
  local nome="$1"
  local tela="$2"
  local espera="$3"
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
  xcrun simctl launch "$UDID" "$BUNDLE" -capturaTela "$tela"
  sleep "$espera"
  xcrun simctl io "$UDID" screenshot "screenshots/${nome}.png"
  echo "Saved screenshots/${nome}.png"
}

capturar inicio inicio 6
capturar manual manual 5
capturar resultado resultado 6
capturar historico historico 5
capturar criterio criterio 5

ls -la screenshots
