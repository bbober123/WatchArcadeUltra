#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || { echo "Install XcodeGen first (brew install xcodegen)."; exit 1; }
xcodebuild -version
xcodebuild -showsdks
xcodegen generate
rm -rf build
mkdir -p build/phone build/watch dist
swiftc Shared/Game.swift Shared/CityEngine.swift Shared/BlockWorld.swift Shared/ActionArcade.swift Shared/BonusGames.swift Shared/WristLab.swift Shared/CrownGames.swift Shared/SensorGames.swift Tests/Smoke.swift -o build/engine-tests
./build/engine-tests
# Build the independent binary targets, then assemble the legacy Watch/ directory
# explicitly: WatchBridge expects this layout rather than Xcode 26's PlugIns/.
xcodebuild -project WatchArcadeUltra.xcodeproj -scheme WatchArcadeUltra \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$PWD/build/DerivedPhone" CONFIGURATION_BUILD_DIR="$PWD/build/phone" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build
xcodebuild -project WatchArcadeUltra.xcodeproj -scheme ArcadeWatch \
  -configuration Release -destination 'generic/platform=watchOS' \
  -derivedDataPath "$PWD/build/DerivedWatch" CONFIGURATION_BUILD_DIR="$PWD/build/watch" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO ARCHS=arm64_32 ONLY_ACTIVE_ARCH=NO build
mkdir -p build/package/Payload
ditto build/phone/WatchArcadeUltra.app build/package/Payload/WatchArcadeUltra.app
mkdir -p build/package/Payload/WatchArcadeUltra.app/Watch
ditto build/watch/ArcadeWatch.app build/package/Payload/WatchArcadeUltra.app/Watch/ArcadeWatch.app
# Ad-hoc signatures are placeholders only; they do not authorize device installation.
# The Windows signing tool must replace both with device-specific signatures/profiles.
codesign --force --sign - build/package/Payload/WatchArcadeUltra.app/Watch/ArcadeWatch.app
codesign --force --sign - build/package/Payload/WatchArcadeUltra.app
rm -f dist/WatchArcadeUltra.ipa
(cd build/package && /usr/bin/zip -qry ../../dist/WatchArcadeUltra.ipa Payload)
python3 Scripts/verify-ipa.py dist/WatchArcadeUltra.ipa
shasum -a 256 dist/WatchArcadeUltra.ipa > dist/SHA256SUMS.txt
