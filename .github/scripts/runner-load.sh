#!/usr/bin/env bash
# Shows how busy a CI runner is: runner-load.sh record|settle
#   record  prints the busiest processes every minute, for at most 75 minutes
#   settle  waits until half of the CPU is idle, for at most 10 minutes; it never fails
# The output is public on CI, so it names processes without their arguments or paths.
set -uo pipefail

now() { date -u +%H:%M:%SZ; }

case "${1:-}" in
  record)
    echo "== $(now) $(sysctl -n hw.ncpu) CPUs, $(($(sysctl -n hw.memsize) / 1048576)) MB of memory"
    for _ in {1..75}; do
      echo "== $(now) load $(sysctl -n vm.loadavg), swap $(sysctl -n vm.swapusage)"
      echo "By CPU (%CPU, KB of memory, name)"
      ps -Aceo pcpu=,rss=,comm= -r | head -8
      echo "By memory"
      ps -Aceo pcpu=,rss=,comm= -m | head -5
      sleep 60
    done
    ;;
  settle)
    calm=0
    while ((SECONDS < 600)); do
      # The first sample of top covers the time since boot; the second one covers the last 5 seconds.
      idle=$(top -l 2 -n 0 -s 5 | awk '/^CPU usage/ { value = $7 } END { print int(value) }')
      echo "== $(now) CPU ${idle:-0}% idle, load $(sysctl -n vm.loadavg)"
      if ((${idle:-0} >= 50)); then calm=$((calm + 1)); else calm=0; fi
      if ((calm == 3)); then echo "Settled after ${SECONDS}s: 3 samples in a row with 50% idle or more"; exit 0; fi
      sleep 5
    done
    echo "Not settled after ${SECONDS}s; the tests start anyway"
    ;;
  *) echo "Usage: runner-load.sh record|settle" >&2; exit 1 ;;
esac
