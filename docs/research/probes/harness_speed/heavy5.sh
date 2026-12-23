#!/bin/bash
# Heavy run 5 of claude/harness_speed: v1.25 against master on the 24 against 24 panel at idle caps 30 and 60 in
# the same batch, six mirrored pairs each, launched 20 s apart. The 30 arm is the same-runner, same-mission control
# for heavy1's 60 result (the baseline ran on an earlier harness with a different mission digest); the 60 arm adds
# six pairs to heavy1's six.
set -u
TAG=heavy5; ROUND=1; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner" || exit 2
note "start at $(git rev-parse --short HEAD); sharing: $(sharing)"
python3 -I "$W/tmp/hs/py/ctr_cpu.py" 1800 > "$L/heavy5_ctr.tsv" 2>/dev/null & S=$!
SC=broken_ground_24v24_w,broken_ground_24v24_e
tf() { python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed "$2" --idle-fps "$1" > "$L/h5_tf$1.out" 2>&1
  note "teamfight A/B cap $1 seed $2 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/h5_tf$1.out" | head -1); sharing: $(sharing)"; }
tf 30 20261229 & sleep 20; tf 60 20261230 & wait
kill $S 2>/dev/null
note "done"
