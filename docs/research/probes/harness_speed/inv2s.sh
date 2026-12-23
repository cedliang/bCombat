#!/bin/bash
# Small run (wind-down, short): test_halt_position after test_smoke_evidence, which shares two of its cells and
# preceded it when it failed under the written plan, then alone. Two each, one mission at a time, branch worktree.
set -u
TAG=inv2s; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
one() {  # label, args
  python3 tools/run_tests.py --no-build -j 1 "${@:2}" --save-log "$L/i2s_$1.rpt" > "$L/i2s_$1.out" 2>&1
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/i2s_$1.out" | tr -s ' ') $(grep -m1 -o 'FAIL test_[a-z_]*: .\{0,90\}' "$L/i2s_$1.rpt")"
}
for i in 1 2; do
  one smoke_then_$i --fixed-shards -k test_smoke_evidence,test_halt_position
  one halt_alone_$i -k test_halt_position
done
note "done"
