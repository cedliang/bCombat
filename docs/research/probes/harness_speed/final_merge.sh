#!/bin/bash
# Heavy run: full suites on the trial merge (master + the teamfight harness + this branch) with the final written plan at
# the automatic count, four times, and once on the default plan.
set -u
TAG=final_merge; source "$(dirname "$0")/common.sh"
cd "$W/tmp/merge_trial" || exit 2
note "start at $(git rev-parse --short HEAD) tree $(git rev-parse --short HEAD^{tree}); sharing: $(sharing)"
full() {  # label, args
  python3 tools/run_tests.py --no-build --hc -j auto "${@:2}" --save-log "$L/fm_$1.rpt" > "$L/fm_$1.out" 2>&1
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/fm_$1.out") $(grep -m1 '^Elapsed' "$L/fm_$1.out"); sharing: $(sharing)"
}
full w1 --fixed-shards; full w2 --fixed-shards; full d1; full w3 --fixed-shards; full w4 --fixed-shards
note done
