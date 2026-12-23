#!/bin/bash
# edit.sh: the waypoint-edit fight, every arm and v1.25 against master, three mirrored pairs of each orientation, cap 30.
set -u
W=${LATE_STALL_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)} || exit 2  # holds the runner checkout tmp/runner
L=$W/tmp/ls; mkdir -p "$L"; cd "$W/tmp/runner" || exit 2
note() { echo "$(date +%T) $*" | tee -a "$L/edit.notes"; }
run() { python3 tools/run_tests.py ab --base c95a855 --head "$2" -k bench_teamfight --scenario route_edit_24v24_w,route_edit_24v24_e \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed "$3" --idle-fps 30 > "$L/edit.$1.log" 2>&1
  note "edit $1 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/edit.$1.log" | head -1)"; }
note "runner $(git rev-parse --short HEAD)"
run armA 343083ae6a7db676907805c932422d07be1e6bfb 2026122341 & sleep 20; run armF 4be99c684faf415b142635f95bfa565158fe4e82 2026122342 & wait
run armB2 6f3dd612f191824de8952411d682a6e04f273b10 2026122343 & sleep 20; run v125 527e4d9 2026122344 & wait
note done
