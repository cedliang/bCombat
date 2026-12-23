#!/bin/bash
# Big run: does test_halt_position fail only after test_task_invariants? All 4 recorded failures (of 43 runs) had it earlier in
# the same mission, 0 of 21 runs without it failed. Eight fresh servers per batch, by turns, two batches each.
set -u
TAG=haltpos; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner6" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
one() {
  python3 tools/run_tests.py --no-build -k "$2" --repeat 8 --timeout 400 --save-log "$L/hp_$1.rpt" > "$L/hp_$1.out" 2>&1
  note "$1 rc=$? $(grep -c 'PASS test_halt_position"' "$L/hp_$1.out") pass $(grep -c 'FAIL test_halt_position:' "$L/hp_$1.out") fail"
}
one after_1 test_task_invariants,test_halt_position; one alone_1 test_halt_position
one alone_2 test_halt_position; one after_2 test_task_invariants,test_halt_position
note "done; sharing: $(sharing)"
