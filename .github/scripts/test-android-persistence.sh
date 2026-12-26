#!/usr/bin/env bash
# Check that cookie changes survive the end of the app process.
# Install the debug app and its test APK first. Set ANDROID_SERIAL if more than one device is connected.
set -euo pipefail

runner=nitrocookies.example.test/androidx.test.runner.AndroidJUnitRunner
failed=0

phase() {
  adb shell am instrument -w -e class com.margelo.nitro.nitrocookies.CookiePersistenceTest "$@" "$runner" | tr -d '\r'
}

# check <operation> <cookie stored before it> <cookie names expected after it>
check() {
  local output
  output=$(phase -e phase prepare -e stored "$2")
  if ! grep -q '^OK (1 test)' <<<"$output"; then
    echo "FAIL $1: could not prepare: $output"; failed=1; return
  fi
  phase -e phase "$1" >/dev/null || true # the process ends itself
  output=$(phase -e phase read ${3:+-e expected "$3"})
  if grep -q '^OK (1 test)' <<<"$output"; then
    echo "PASS $1"
  else
    echo "FAIL $1: $(grep -m1 'expected:' <<<"$output" || echo "$output")"; failed=1
  fi
}

# The first two show that a prepared cookie is on disk, so the deletions below have work to do.
check nothing persistent kept
check nothing session kept
check set none kept
check setMany none kept
check setFromResponse none kept
check clearAll persistent ''
check clearByName persistent ''
check clearCookie persistent ''
check removeSessionCookies session ''
exit $failed
