#!/bin/bash
# edit1.sh TAG HEAD SEED: the waypoint-edit fight for one arm, as in edit.sh.
set -u
W=${LATE_STALL_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)} || exit 2  # holds the runner checkout tmp/runner
L=$W/tmp/ls; mkdir -p "$L"; cd "$W/tmp/runner" || exit 2
python3 tools/run_tests.py ab --base c95a855 --head "$2" -k bench_teamfight --scenario route_edit_24v24_w,route_edit_24v24_e \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed "$3" --idle-fps 30 > "$L/edit.$1.log" 2>&1
echo "$(date +%T) edit $1 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/edit.$1.log" | head -1)" | tee -a "$L/edit1.notes"
