#!/bin/bash
# Heavy run: v1.25 against itself on the 24 against 24 panel with an instrument on its legacy recovery (every call on an
# attacking leader with the state of each gate, and exact zero speed per frame). Caps 30 and 60 in one batch, four servers each.
set -u
TAG=recprobe; source "$(dirname "$0")/common.sh"
cd "$W/tmp/probe_runner" || exit 2
note "start at $(git rev-parse --short HEAD) + recovery_probe.diff; sharing: $(sharing)"
SC=broken_ground_24v24_w,broken_ground_24v24_e
r() { python3 tools/run_tests.py ab --base 527e4d9 --head 527e4d9 -k bench_teamfight --scenario $SC \
  --repeat "$3" -j "$4" --fresh-missions --randomize-order --order-seed "$2" --idle-fps "$1" > "$L/rp$1_$2.out" 2>&1
  note "recovery probe cap $1 seed $2 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/rp$1_$2.out" | head -1); sharing: $(sharing)"; }
r 30 "$1" "$2" "$3" & sleep 10; r 60 "$(( $1 + 1 ))" "$2" "$3" & wait
note "done"
