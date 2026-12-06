#!/usr/bin/env bash
# Usage: scripts/smoke.sh <rn|nitro-ui> <ios|android>
#
# rn: builds the example app in Release with ENTRY_FILE=index.smoke.js, so the bundle registers
# example/src/smoke.tsx instead of the playground. No Metro is needed, and normal builds
# (index.js) are unchanged.
# nitro-ui: builds example-nitro-ui in Release with the NitroUI CLI (Bun).
# The app logs one "SMOKE <host> ..." line per NitroCookies member, then
# "SMOKE DONE pass=<n> fail=<m>". Exit 0 only when fail=0 and every member reported ok.
# SMOKE_MEMBERS (comma list) overrides the expected members, for a partial smoke app.
#
# Prerequisites: yarn install and yarn nitrogen (rn), bun install (nitro-ui).
# iOS rn runs `react-native spm` first (SwiftPM integration, Nitro v1).
# Targets: SMOKE_IOS_UDID (default: first available iPhone simulator);
#          ANDROID_SERIAL (default: first emulator-* in adb devices).
# Logs: SMOKE_LOG_DIR (default: build/smoke).
set -euo pipefail

[[ "${1:-}" =~ ^(rn|nitro-ui)$ && "${2:-}" =~ ^(ios|android)$ ]] || {
  echo "usage: $0 <rn|nitro-ui> <ios|android>" >&2
  exit 2
}
host=$1
platform=$2
root=$(cd "$(dirname "$0")/.." && pwd)
example=$root/example
logs=${SMOKE_LOG_DIR:-$root/build/smoke}
timeout_s=180
mkdir -p "$logs"
build_log=$logs/$host-$platform-build.log
app_log=$logs/$host-$platform.log
: >"$app_log"

if [[ -n ${SMOKE_MEMBERS:-} ]]; then
  expected=$(tr ',' '\n' <<<"$SMOKE_MEMBERS")
else
  expected=$(node "$root/scripts/compare-public-api.mjs" |
  node -e 'const api = JSON.parse(require("fs").readFileSync(0, "utf8"));
console.log(api.NitroCookies.members.map((m) => m.name).join("\n"))')
fi
expected_count=$(wc -l <<<"$expected" | tr -d ' ')
echo "expected members: $expected_count"

# Polls until SMOKE DONE, the timeout, or the app process disappears.
# alive() refreshes $app_log and succeeds while the app process runs.
wait_for_done() {
  local started=$SECONDS running
  while ((SECONDS - started < timeout_s)); do
    if alive; then running=1; else running=0; fi
    grep -q 'SMOKE DONE' "$app_log" && return 0
    if ((running == 0 && SECONDS - started > 15)); then
      echo "app process exited before SMOKE DONE (crash?)" >&2
      return 1
    fi
    sleep 2
  done
  echo "no SMOKE DONE within ${timeout_s}s" >&2
  return 1
}

if [[ $platform == ios ]]; then
  udid=${SMOKE_IOS_UDID:-$(xcrun simctl list devices available -j | node -e '
const { devices } = JSON.parse(require("fs").readFileSync(0, "utf8"));
const d = Object.values(devices).flat().find((d) => d.name.startsWith("iPhone"));
if (d) console.log(d.udid);')}
  [[ -n $udid ]] || { echo "no iPhone simulator available" >&2; exit 1; }
  echo "simulator: $udid"
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null

  if [[ $host == nitro-ui ]]; then
    echo "building (log: $build_log)"
    if ! (cd "$root/example-nitro-ui" && bun run nitro-ui prepare && bun run ios --device "$udid" --release) \
      >"$build_log" 2>&1; then
      tail -20 "$build_log" >&2
      exit 1
    fi
    # The CLI installs and launches; relaunch below with the log stream attached.
    bundle_id=com.example.nitrocookiesexample
    log_subsystem=$bundle_id
  else
  # SwiftPM integration: `react-native spm` regenerates the autolinked packages (ignored by git).
  echo "react-native spm"
  (cd "$example" && yarn react-native spm --yes) >"$build_log.spm" 2>&1 || { tail -20 "$build_log.spm" >&2; exit 1; }
  echo "building (log: $build_log)"
  dd=$root/build/smoke/ios-derived-data
  if ! xcodebuild -project "$example/ios/NitroCookiesExample.xcodeproj" \
    -scheme NitroCookiesExample -configuration Release -sdk iphonesimulator \
    -destination "id=$udid" -derivedDataPath "$dd" \
    ENTRY_FILE=index.smoke.js build >"$build_log" 2>&1; then
    tail -20 "$build_log" >&2
    exit 1
  fi
  app=$dd/Build/Products/Release-iphonesimulator/NitroCookiesExample.app
  bundle_id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
  xcrun simctl terminate "$udid" "$bundle_id" 2>/dev/null || true
  xcrun simctl install "$udid" "$app"
  log_subsystem=com.facebook.react.log
  fi

  xcrun simctl terminate "$udid" "$bundle_id" 2>/dev/null || true
  xcrun simctl spawn "$udid" log stream --level info --style compact \
    --predicate "subsystem == \"$log_subsystem\" AND eventMessage CONTAINS \"SMOKE \"" \
    >"$logs/$host-ios-raw.log" 2>&1 &
  log_pid=$!
  trap 'kill $log_pid 2>/dev/null || true' EXIT
  sleep 2
  xcrun simctl launch "$udid" "$bundle_id" >/dev/null
  alive() {
    grep -oE "SMOKE ($host|DONE) .*" "$logs/$host-ios-raw.log" >"$app_log" || true
    xcrun simctl spawn "$udid" launchctl list | grep "UIKitApplication:$bundle_id" >/dev/null
  }
else
  export ANDROID_HOME=${ANDROID_HOME:-$HOME/Library/Android/sdk}
  adb=$ANDROID_HOME/platform-tools/adb
  serial=${ANDROID_SERIAL:-$("$adb" devices | awk '/^emulator-[0-9]+\tdevice$/ { print $1; exit }')}
  [[ -n $serial ]] || { echo "no Android emulator found; set ANDROID_SERIAL" >&2; exit 1; }
  echo "device: $serial"
  "$adb" -s "$serial" wait-for-device
  abi=$("$adb" -s "$serial" shell getprop ro.product.cpu.abi | tr -d '\r')

  if [[ $host == nitro-ui ]]; then
    echo "building (log: $build_log)"
    if ! (cd "$root/example-nitro-ui" && bun run nitro-ui prepare && bun run android --device "$serial" --release) \
      >"$build_log" 2>&1; then
      tail -20 "$build_log" >&2
      exit 1
    fi
    package=com.example.nitrocookiesexample
    log_tag=NitroUI
  else

  # The Release variant fails dex merging (duplicate com.facebook.fbreact.specs classes from the
  # library's codegen), so build Debug and make the RN plugin bundle ENTRY_FILE into it.
  # With no Metro on 8081, the debug app falls back to the bundled JS.
  init_script=$root/build/smoke/bundle-debug.init.gradle
  mkdir -p "$(dirname "$init_script")"
  cat >"$init_script" <<'GRADLE'
allprojects {
  plugins.withId("com.facebook.react") {
    if (project.plugins.hasPlugin("com.android.application")) {
      project.extensions.getByName("react").debuggableVariants.set([])
    }
  }
}
GRADLE
  echo "building $abi (log: $build_log)"
  if ! (cd "$example/android" && ENTRY_FILE=index.smoke.js ./gradlew :app:assembleDebug \
    -I "$init_script" -PreactNativeArchitectures="$abi" --console=plain) >"$build_log" 2>&1; then
    tail -20 "$build_log" >&2
    exit 1
  fi
  package=nitrocookies.example
  "$adb" -s "$serial" install -r "$example/android/app/build/outputs/apk/debug/app-debug.apk" >/dev/null
  log_tag=ReactNativeJS
  fi
  "$adb" -s "$serial" shell am force-stop "$package"
  "$adb" -s "$serial" logcat -c
  "$adb" -s "$serial" shell am start -n "$package/.MainActivity" >/dev/null
  alive() {
    "$adb" -s "$serial" logcat -d -s "$log_tag:I" | grep -oE "SMOKE ($host|DONE) .*" >"$app_log" || true
    "$adb" -s "$serial" shell pidof "$package" >/dev/null
  }
fi

wait_for_done || { cat "$app_log"; exit 1; }
alive || true
cat "$app_log"

done_line=$(grep -m1 'SMOKE DONE' "$app_log")
pass=$(sed -E 's/.*pass=([0-9]+).*/\1/' <<<"$done_line")
fail=$(sed -E 's/.*fail=([0-9]+).*/\1/' <<<"$done_line")
missing=$(while read -r member; do
  grep -qE "^SMOKE $host $member (sync|async) ok " "$app_log" || echo "$member"
done <<<"$expected")

echo "result: pass=$pass fail=$fail expected=$expected_count log=$app_log"
if [[ $fail != 0 || $pass != "$expected_count" || -n $missing ]]; then
  [[ -n $missing ]] && echo "members without an ok line: $(tr '\n' ' ' <<<"$missing")" >&2
  exit 1
fi
