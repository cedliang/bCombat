#!/bin/bash
# Heavy run: cold full suites on the written plan at the automatic count, every server at 60 against stock rates, by turns.
# After three clean runs of three at 60 and none of three at stock rates in heavy4: are suites cleaner at 60?
set -u
TAG=plan60; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner5" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
full() {  # label, args
  python3 tools/run_tests.py --no-build --hc -j auto --fixed-shards "${@:2}" --save-log "$L/p6_$1.rpt" > "$L/p6_$1.out" 2>&1
  note "$1 rc=$? $(grep -m1 '^Verdict' "$L/p6_$1.out") $(grep -m1 '^Elapsed' "$L/p6_$1.out"); sharing: $(sharing)"
}
for i in 1 2 3 4 5; do
  if [ $((i % 2)) -eq 1 ]; then full s60_$i --idle-fps 60 --limit-fps 60; full s30_$i; else full s30_$i; full s60_$i --idle-fps 60 --limit-fps 60; fi
done
note "done"
