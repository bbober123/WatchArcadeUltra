#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate --spec project-health.yml
xcodebuild -project WatchArcadeUltra.xcodeproj -scheme WatchArcadeUltra -configuration Release -destination 'generic/platform=iOS' -derivedDataPath "$PWD/build/HealthPhone" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build
xcodebuild -project WatchArcadeUltra.xcodeproj -scheme ArcadeWatch -configuration Release -destination 'generic/platform=watchOS' -derivedDataPath "$PWD/build/HealthWatch" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO ARCHS=arm64_32 ONLY_ACTIVE_ARCH=NO build
echo "HealthKit variant compiled only. Requires separate authorized provisioning for installation."
