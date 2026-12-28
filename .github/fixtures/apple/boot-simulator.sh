#!/usr/bin/env bash
# Boots a simulator on a CI runner, waits until it is ready, and sets the step output `udid`.
# A CI runner has no other users, so any simulator will do. Outside CI, name an existing one instead.
set -euo pipefail

case "${1:-}" in
  ios) runtime='.iOS-' ;;
  tvos) runtime='.tvOS-' ;;
  *) echo "Usage: boot-simulator.sh ios|tvos" >&2; exit 1 ;;
esac
: "${GITHUB_OUTPUT:?Run this script on CI only}"

udid=$(xcrun simctl list devices available --json | node -e '
  const { devices } = JSON.parse(require("fs").readFileSync(0, "utf8"));
  const device = Object.entries(devices)
    .filter(([runtime]) => runtime.includes(process.argv[1]))
    .flatMap(([, available]) => available)[0];
  if (!device) {
    console.error("No available simulator; install the requested platform runtime in Xcode.");
    process.exit(1);
  }
  console.error(`${device.name} ${device.udid}`);
  process.stdout.write(device.udid);
' "$runtime")
echo "udid=$udid" >> "$GITHUB_OUTPUT"
xcrun simctl bootstatus "$udid" -bd
