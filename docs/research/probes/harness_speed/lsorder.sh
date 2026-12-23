#!/bin/bash
# Heavy run (Headless Client tests repeated): the client shard with test_hc_long_strides second against the same shard with
# it near the end, eight fresh server and client pairs per batch, two batches each by turns. The probe adds the client's
# own setting to the test's reply (scratch checkout only).
set -u
TAG=lsorder; source "$(dirname "$0")/common.sh"
cd "$W/tmp/ls_probe" || exit 2
K=test_settings_init,test_suppression_fsm,test_smoke_release,test_hearing_evidence,test_hc_long_strides,test_attack_codex,test_mp_hearing
note "start at $(git rev-parse --short HEAD) with the probe; sharing: $(sharing)"
one() {  # label, plan file
  cp "$2" tools/test_harness/shard_plan.json
  python3 tools/run_tests.py --no-build --hc --fixed-shards -j 8 -k $K --repeat 8 --timeout 500 --save-log "$L/lo_$1.rpt" > "$L/lo_$1.out" 2>&1
  note "$1 rc=$? $(grep -c 'PASS test_hc_long_strides"' "$L/lo_$1.out") pass $(grep -c 'FAIL test_hc_long_strides:' "$L/lo_$1.out") fail"
}
P=$W/tmp/hs2
one second_1 $P/plan_old.json; one late_1 $P/plan_new.json
one late_2 $P/plan_new.json; one second_2 $P/plan_old.json
git checkout -q -- tools/test_harness/shard_plan.json
note "done; sharing: $(sharing)"
