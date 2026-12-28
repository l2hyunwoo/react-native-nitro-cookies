#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
platform=${1:?Usage: test-apple.sh ios|tvos <simulator UDID>}
case "$platform" in
  ios) simulator='iOS Simulator' ;;
  tvos) simulator='tvOS Simulator' ;;
  *) echo "Unsupported platform: $platform" >&2; exit 1 ;;
esac

device=${2:-}
if [[ -z $device ]]; then
  echo "Pass the UDID of an existing $simulator (list: xcrun simctl list devices available)" >&2
  exit 1
fi

phase() { echo "== $(date -u +%H:%M:%SZ) $*"; }

fixture="$repo/build/$platform"
mkdir -p "$fixture"
rm -f "$fixture/"*.swift
cp "$repo/.github/fixtures/apple/"* "$repo/.github/fixtures/$platform/"* "$fixture/"
# The internal timeout helper is tested directly; `import NitroCookies` cannot reach it.
cp "$repo/package/ios/WebKitStoreTimeout.swift" "$fixture/"
# A separate Yarn project keeps the example's React Native dependency intact.
touch "$fixture/yarn.lock"
cd "$fixture"
phase "Set up the test project"
YARN_ENABLE_IMMUTABLE_INSTALLS=false yarn install --mode=skip-build

export NITRO_COOKIES_ROOT="$repo"
export NITRO_COOKIES_PLATFORM="$platform"
ruby create-project.rb
pod install

phase "Build the tests"
xcodebuild build-for-testing \
  -workspace NitroCookiesHost.xcworkspace -scheme NitroCookiesHost \
  -destination "generic/platform=$simulator" \
  -derivedDataPath DerivedData ARCHS="$(uname -m)" CODE_SIGNING_ALLOWED=NO

# Collecting simulator diagnostics can take over 10 minutes on CI and break the result bundle.
# The bundle records the stack of a timed-out test without them.
rm -rf TestResults.xcresult
phase "Start the tests"
xcodebuild test-without-building \
  -workspace NitroCookiesHost.xcworkspace -scheme NitroCookiesHost \
  -destination "platform=$simulator,id=$device" \
  -derivedDataPath DerivedData \
  -resultBundlePath TestResults.xcresult \
  -parallel-testing-enabled NO -test-timeouts-enabled YES \
  -maximum-test-execution-time-allowance 60 \
  -collect-test-diagnostics never CODE_SIGNING_ALLOWED=NO
