#!/bin/bash
# Small run: replay the order before test_perception's and test_initiative's failures in the written-plan
# automatic-count run (s1_fixed_auto) and the default -j 4 run (bA_lpt_j4_default), one mission at a time.
# test_initiative followed test_cover_hold in both. Then each test alone, and the pair on the base.
set -u
TAG=inv1; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
one() {  # label, dir, args
  ( cd "$2" && python3 tools/run_tests.py --no-build -j 1 "${@:3}" --save-log "$L/i1_$1.rpt" > "$L/i1_$1.out" 2>&1 )
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/i1_$1.out" | tr -s ' ') $(grep -m1 -o 'FAIL test_[a-z_]*: .\{0,90\}' "$L/i1_$1.rpt")"
}
B=$W/tmp/base_runner
for i in 1 2; do
  one s7pre_$i "$W" --fixed-shards -k test_smoke_init,test_cover_launch,test_search_return,test_cover_hold,test_initiative
  one pair_branch_$i "$W" -k test_cover_hold,test_initiative
  one pair_base_$i "$B" -k test_cover_hold,test_initiative
  one init_alone_$i "$W" -k test_initiative
done
for i in 1 2 3; do one s4pre_$i "$W" --fixed-shards -k test_cover_cooldown,test_perception; done
for i in 1 2; do one perc_alone_$i "$W" -k test_perception; done
note "done"
