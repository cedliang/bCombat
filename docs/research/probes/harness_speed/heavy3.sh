#!/bin/bash
# Heavy run 3 of claude/harness_speed: same-build spread of master at idle caps 30 and 60.
# Movement (bench_hop, all nine turns), contact (bench_contact open_200m), order timing (bench_cover_launch)
# and squad advance (bench_steady_travel travel_ambush). Two batches of four pairs per cap; both caps together,
# launch order flipped between batches.
set -u
TAG=heavy3; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner6" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
TRACE=$(trace_flag); note "trace flag '$TRACE'"
SC=bench_hop/,open_200m,bench_cover_launch/,travel_ambush
aa() { python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_hop,bench_contact,bench_cover_launch,bench_steady_travel \
  --scenario "$SC" --repeat 4 -j 8 --idle-fps "$1" $TRACE > "$L/h3_aa$1_$2.out" 2>&1
  note "A/A cap $1 batch $2 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/h3_aa$1_$2.out" | head -1); sharing: $(sharing)"; }
aa 30 a & sleep 20; aa 60 a & wait
aa 60 b & sleep 20; aa 30 b & wait
note "done"
