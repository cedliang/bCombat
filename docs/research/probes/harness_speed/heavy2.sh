#!/bin/bash
# Heavy run 2 of claude/harness_speed: the positive control at both caps. Parent of Keep Moving Under Fire against
# master on the squad ambush, three pairs per cap per batch, both caps at once, launch order flipped in batch b.
set -u
TAG=heavy2; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
TRACE=$(trace_flag); note "trace flag '$TRACE'"
pc() { python3 tools/run_tests.py ab --base 72629aa --head c95a855 -k bench_steady_travel --scenario travel_ambush \
  --repeat 3 -j 6 --idle-fps "$1" $TRACE > "$L/h2_pc$1_$2.out" 2>&1
  note "positive control cap $1 batch $2 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/h2_pc$1_$2.out" | head -1); sharing: $(sharing)"; }
pc 30 a & sleep 20; pc 60 a & wait
pc 60 b & sleep 20; pc 30 b & wait
note "done"
