#!/bin/bash
# Small run: replay the written plan's order before test_halt_position's failure in s1_fixed_auto, then with only
# the test that shares its ground before it, then alone. One mission at a time.
set -u
TAG=inv2; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner3" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
one() {  # label, args
  python3 tools/run_tests.py --no-build -j 1 "${@:2}" --save-log "$L/i2_$1.rpt" > "$L/i2_$1.out" 2>&1
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/i2_$1.out" | tr -s ' ') $(grep -m1 -o 'FAIL test_[a-z_]*: .\{0,90\}' "$L/i2_$1.rpt")"
}
for i in 1 2 3; do
  one s5pre_$i --fixed-shards -k test_cover_followers,test_smoke_evidence,test_contact_loss,test_task_invariants,test_halt_position
  one smoke_then_$i --fixed-shards -k test_smoke_evidence,test_halt_position
done
for i in 1 2 3; do one halt_alone_$i -k test_halt_position; done
note "done"
