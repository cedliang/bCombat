#!/bin/bash
# Big run A of claude/harness_speed, from the final code tip (runner3): cold full runs at -j 4, written plan,
# default plan with every option at its default (the branch's full suite at defaults), written plan.
# Shares the machine with at most one heavy and three small runs: wall times are recorded with what shared.
set -u
TAG=bigA; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner3" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
full() {  # label, args
  rm -f .hemttout/test/timings.history.json; cp "$F" .hemttout/test/timings.json
  note "full $1 start uptime $(cut -d' ' -f1 /proc/uptime); sharing: $(sharing)"
  python3 tools/run_tests.py --no-build --hc "${@:2}" --save-log "$L/bA_$1.rpt" > "$L/bA_$1.out" 2>&1
  note "full $1 rc=$? $(grep -m1 '^Verdict' "$L/bA_$1.out") $(grep -m1 '^Elapsed' "$L/bA_$1.out"); sharing: $(sharing)"
}
full fixed_j4_1 -j 4 --fixed-shards
full lpt_j4_default -j 4
full fixed_j4_2 -j 4 --fixed-shards
cp "$F" .hemttout/test/timings.json
note "done"
