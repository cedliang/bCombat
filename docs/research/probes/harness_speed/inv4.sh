#!/bin/bash
# Small run: test_attack_cover alone in a fresh mission, on the branch and on the base, alternating.
# It failed K1 in the second written-plan -j 4 run (bA_fixed_j4_2), the known shortfall of about one in five.
set -u
TAG=inv4; source "$(dirname "$0")/common.sh"
note "start; sharing: $(sharing)"
one() {  # label, dir
  ( cd "$2" && python3 tools/run_tests.py --no-build -j 1 -k test_attack_cover --save-log "$L/i4_$1.rpt" > "$L/i4_$1.out" 2>&1 )
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/i4_$1.out" | tr -s ' ') $(grep -m1 -o 'FAIL test_[a-z_]*: .\{0,60\}' "$L/i4_$1.rpt")"
}
for i in 1 2 3 4; do one branch_$i "$W/tmp/runner3"; one base_$i "$W/tmp/base_runner"; done
note "done"
