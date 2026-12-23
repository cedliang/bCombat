#!/bin/bash
# Heavy run (Headless Client tests repeated): test_hc_long_strides after test_settings_init, as in both plans, six fresh
# server and client pairs per batch: stock rates (client shard uncapped) and server and client held at 60, by turns, two batches each.
set -u
TAG=hcls; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner6" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
one() {
  python3 tools/run_tests.py --no-build --hc -k test_settings_init,test_hc_long_strides --repeat 6 --timeout 400 "${@:2}" --save-log "$L/ls_$1.rpt" > "$L/ls_$1.out" 2>&1
  note "$1 rc=$? $(grep -c 'PASS test_hc_long_strides"' "$L/ls_$1.out") pass $(grep -c 'FAIL test_hc_long_strides:' "$L/ls_$1.out") fail"
}
one stock_1; one cap60_1 --idle-fps 60 --limit-fps 60; one cap60_2 --idle-fps 60 --limit-fps 60; one stock_2
note "done; sharing: $(sharing)"
