#!/bin/bash
# Small run: test_hc_locality alone with its client, on the branch and on the base, alternating.
# The default -j 4 run on the branch (bA_lpt_j4_default) failed its "new destination and real progress" check.
set -u
TAG=inv3; ROUND=1; source "$(dirname "$0")/common.sh"
note "start; sharing: $(sharing)"
one() {  # label, dir
  ( cd "$2" && python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_locality --save-log "$L/i3_$1.rpt" > "$L/i3_$1.out" 2>&1 )
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/i3_$1.out" | tr -s ' ') $(grep -m1 -o 'FAIL test_[a-z_]*: .\{0,90\}' "$L/i3_$1.rpt")"
}
for i in 1 2; do one branch_$i "$W"; one base_$i "$W/tmp/base_runner"; done
note "done"
