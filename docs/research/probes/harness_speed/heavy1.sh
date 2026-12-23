#!/bin/bash
# Heavy run 1 of claude/harness_speed: the 24 against 24 panel at an idle cap of 60.
# v1.25 against master, six mirrored mission pairs (the baseline's method, three repeats), then the same-build
# control. Four servers at a time. Shares the machine: frame rates are checked per mission afterwards.
set -u
TAG=heavy1; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner" || exit 2
CAP=${CAP:-60}
note "start at $(git rev-parse --short HEAD) cap $CAP; sharing: $(sharing)"
python3 -I "$W/tmp/hs/py/ctr_cpu.py" 2400 > "$L/heavy1_ctr.tsv" 2>/dev/null & S=$!
SC=broken_ground_24v24_w,broken_ground_24v24_e
python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261227 --idle-fps "$CAP" > "$L/h1_tf_ab$CAP.out" 2>&1
note "teamfight A/B rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/h1_tf_ab$CAP.out" | head -1); sharing: $(sharing)"
python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261228 --idle-fps "$CAP" > "$L/h1_tf_aa$CAP.out" 2>&1
note "teamfight A/A rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/h1_tf_aa$CAP.out" | head -1); sharing: $(sharing)"
kill $S 2>/dev/null
note "done"
