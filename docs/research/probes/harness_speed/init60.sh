#!/bin/bash
# Big run: does test_initiative's low failure rate depend on the server's frame rate? Eight fresh servers per batch,
# idle cap 30 and 60 by turns, three batches each.
set -u
TAG=init60; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner6" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
for i in 1 2 3; do
  for cap in $([ $((i % 2)) -eq 1 ] && echo 30 60 || echo 60 30); do
    python3 tools/run_tests.py --no-build -k test_initiative --repeat 8 --timeout 400 --idle-fps $cap --save-log "$L/in_${cap}_$i.rpt" > "$L/in_${cap}_$i.out" 2>&1
    note "cap $cap batch $i rc=$? $(grep -c 'PASS test_initiative"' "$L/in_${cap}_$i.out") pass $(grep -c 'FAIL test_initiative:' "$L/in_${cap}_$i.out") fail"
  done
done
note "done; sharing: $(sharing)"
