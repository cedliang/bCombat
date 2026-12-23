#!/bin/bash
# Heavy run: cold full suites at -j 4, written plan against default plan, four of each, one of each at a time so both
# plans share the same machine load. Order within a pair alternates. The default plan's shards come from the frozen timing cache.
set -u
TAG=fullj4; source "$(dirname "$0")/common.sh"
note "start at $(git -C "$W/tmp/runner2" rev-parse --short HEAD); sharing: $(sharing)"
full() {  # checkout, label, args
  cd "$W/tmp/$1" || return
  rm -f .hemttout/test/timings.history.json; mkdir -p .hemttout/test; cp "$F" .hemttout/test/timings.json
  python3 tools/run_tests.py --no-build --hc "${@:3}" --save-log "$L/fj_$2.rpt" > "$L/fj_$2.out" 2>&1
  note "$2 rc=$? $(grep -m1 '^Verdict' "$L/fj_$2.out") $(grep -m1 '^Elapsed' "$L/fj_$2.out"); sharing: $(sharing)"
}
for i in ${1:-1 2 3 4}; do
  if [ $((i % 2)) -eq 1 ]; then
    ( full runner2 fixed_$i -j 4 --fixed-shards ) & sleep 10; ( full runner3 default_$i -j 4 ) & wait
  else
    ( full runner3 default_$i -j 4 ) & sleep 10; ( full runner2 fixed_$i -j 4 --fixed-shards ) & wait
  fi
done
note "done"
