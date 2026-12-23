#!/bin/bash
# Heavy run: cold full suites at the automatic worker count, alternating plans, one at a time.
set -u
TAG=fullauto; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner2" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
full() {  # label, args
  rm -f .hemttout/test/timings.history.json; cp "$F" .hemttout/test/timings.json
  note "$1 begins, avail $(awk '/MemAvailable/{printf "%.1f", $2/1048576}' /proc/meminfo) GiB"
  python3 tools/run_tests.py --no-build --hc "${@:2}" --save-log "$L/fa_$1.rpt" > "$L/fa_$1.out" 2>&1
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/fa_$1.out") $(grep -m1 '^Elapsed' "$L/fa_$1.out"); sharing: $(sharing)"
}
for i in ${1:-1 2 3 4}; do full fixed_$i -j auto --fixed-shards; full default_$i -j auto; done
note "done"
