#!/bin/bash
# Heavy run 4 of claude/harness_speed: the full suite at today's frame rates against every server at 60.
# Three pairs of concurrent full runs, --hc -j 4, default plan from a frozen timing cache so both runs of a pair,
# and every pair, get the same shards. Each arm has its own checkout. Order within a pair alternates.
#   stock: no client 30 (engine idle cap), client shard uncapped (-limitFPS=1000)
#   cap60: --idle-fps 60 --limit-fps 60 (every server and the client at 60)
set -u
TAG=heavy4; source "$(dirname "$0")/common.sh"
note "start at $(git -C "$W/tmp/runner4" rev-parse --short HEAD); sharing: $(sharing)"
suite() {  # checkout, name, extra args
  cd "$W/tmp/$1" || return
  rm -f .hemttout/test/timings.history.json; cp "$F" .hemttout/test/timings.json
  python3 tools/run_tests.py --no-build --hc -j 4 --step-trace "${@:3}" --save-log "$L/h4_$2.rpt" > "$L/h4_$2.out" 2>&1
  note "$2 rc=$? $(grep -m1 '^Verdict' "$L/h4_$2.out") $(grep -m1 '^Elapsed' "$L/h4_$2.out"); sharing: $(sharing)"
}
for i in 1 2 3; do
  if [ $((i % 2)) -eq 1 ]; then
    ( suite runner4 s30_$i ) & sleep 15; ( suite runner5 s60_$i --idle-fps 60 --limit-fps 60 ) & wait
  else
    ( suite runner5 s60_$i --idle-fps 60 --limit-fps 60 ) & sleep 15; ( suite runner4 s30_$i ) & wait
  fi
done
note "done"
