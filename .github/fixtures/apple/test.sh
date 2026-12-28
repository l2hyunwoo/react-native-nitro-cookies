#!/usr/bin/env bash
# Runs the native tests on a simulator: test.sh ios|tvos [simulator UDID]
# The UDID is required outside CI.
# Builds the library and Nitro from their own Package.swift, with only JSI from React Native.
# Prerequisites: yarn install, yarn nitrogen.
set -euo pipefail

repo=$(cd "$(dirname "$0")/../../.." && pwd)
platform=${1:?Usage: test.sh ios|tvos [simulator UDID]}
case "$platform" in
  ios) simulator='iOS Simulator'; runtime='.iOS-' ;;
  tvos) simulator='tvOS Simulator'; runtime='.tvOS-' ;;
  *) echo "Unsupported platform: $platform" >&2; exit 1 ;;
esac

device=${2:-}
if [[ -z $device && -z ${CI:-} ]]; then
  echo "Pass the UDID of an existing $simulator (list: xcrun simctl list devices available)" >&2
  exit 1
fi
# A CI runner has no other users, so any simulator will do.
device=${device:-$(xcrun simctl list devices available --json | node -e '
  const { devices } = JSON.parse(require("fs").readFileSync(0, "utf8"));
  const device = Object.entries(devices)
    .filter(([runtime]) => runtime.includes(process.argv[1]))
    .flatMap(([, available]) => available)[0];
  if (!device) {
    console.error("No available simulator; install the requested platform runtime in Xcode.");
    process.exit(1);
  }
  process.stdout.write(device.udid);
' "$runtime")}

fixture="$repo/.github/fixtures/apple"
library="$repo/packages/react-native"
nitro="$library/node_modules/react-native-nitro-modules"
jsi="$repo/example/node_modules/react-native/ReactCommon/jsi/jsi"
work="$repo/build/apple/$platform"
[[ -d "$library/nitrogen/generated" ]] || { echo "Run yarn nitrogen first." >&2; exit 1; }

# The manifests use the relative paths of a React Native app: libraries in
# generated/autolinking/libs, and React Native in xcframeworks.
libs="$work/generated/autolinking/libs"
rm -rf "$work/tests" "$work/generated" "$work/xcframeworks" "$work/TestResults.xcresult"
mkdir -p "$work/tests" "$libs/NitroModules" "$work/xcframeworks/Sources/JSI/include/jsi"
cp -R "$fixture/NitroCookiesTests.xcodeproj" "$fixture/Host" "$fixture/Tests" "$work/tests/"
ln -s "$library" "$libs/NitroCookies"
ln -s "$nitro/apple" "$nitro/cpp" "$libs/NitroModules/"
cat "$nitro/Package.swift" "$fixture/NitroModules.append.swift" > "$libs/NitroModules/Package.swift"
cp "$fixture/JSI.package.swift" "$work/xcframeworks/Package.swift"
cp "$jsi/jsi.cpp" "$work/xcframeworks/Sources/JSI/"
cp "$jsi"/{jsi,jsi-inl,instrumentation}.h "$work/xcframeworks/Sources/JSI/include/jsi/"

cd "$work/tests"
status=0
xcodebuild test \
  -project NitroCookiesTests.xcodeproj -scheme Tests \
  -destination "platform=$simulator,id=$device" \
  -derivedDataPath "$work/DerivedData" \
  -resultBundlePath "$work/TestResults.xcresult" \
  -parallel-testing-enabled NO -test-timeouts-enabled YES \
  -maximum-test-execution-time-allowance 60 CODE_SIGNING_ALLOWED=NO || status=$?

# xcodebuild also succeeds when it finds no tests.
xcrun xcresulttool get test-results summary --path "$work/TestResults.xcresult" | node -e '
  const { result, passedTests, failedTests, skippedTests } = JSON.parse(require("fs").readFileSync(0, "utf8"));
  console.log(`${process.argv[1]}: ${result} passed=${passedTests} failed=${failedTests} skipped=${skippedTests}`);
  process.exit(result === "Passed" && passedTests > 0 && failedTests === 0 && skippedTests === 0 ? 0 : 1);
' "$platform"
exit "$status"
