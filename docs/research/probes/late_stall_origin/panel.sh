#!/bin/bash
# panel.sh TAG HEAD_SHA SEED30 SEED60 [log pattern the head must show]
# One smoke mission, then arm against master at both caps, ten mirrored pairs each, in one batch.
set -u
W=${LATE_STALL_ROOT:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel)} || exit 2  # holds the runner checkout tmp/runner
TAG=$1; HEAD=$2; S30=$3; S60=$4; PAT=${5:-}
L=$W/tmp/ls; mkdir -p "$L"; cd "$W/tmp/runner" || exit 2
note() { echo "$(date +%T) $*" | tee -a "$L/$TAG.notes"; }
note "runner $(git rev-parse --short HEAD) head $HEAD seeds $S30 $S60; containers now: $(docker ps --format '{{.Names}}' | grep -c bcombat-test)"
python3 tools/run_tests.py ab --base c95a855 --head "$HEAD" -k bench_teamfight --scenario broken_ground_24v24_w --repeat 1 -j 2 > "$L/$TAG.smoke.log" 2>&1
rc=$?; id=$(grep -o 'ab1-[0-9a-f]*' "$L/$TAG.smoke.log" | head -1); d=.hemttout/test/ab/$id
note "smoke rc=$rc $id"
[ $rc -eq 0 ] || { note "smoke failed, stopping"; exit 1; }
if [ -n "$PAT" ]; then
  n=$(cat $d/head-s*.log | grep -c "$PAT"); b=$(cat $d/base-s*.log | grep -c "$PAT")
  note "pattern lines head $n base $b"
  [ "$n" -gt 0 ] && [ "$b" -eq 0 ] || { note "pattern check failed, stopping"; exit 1; }
fi
SC=broken_ground_24v24_w,broken_ground_24v24_e
run() { python3 tools/run_tests.py ab --base c95a855 --head "$HEAD" -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed "$2" --idle-fps "$1" > "$L/$TAG.$1.log" 2>&1
  note "cap $1 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/$TAG.$1.log" | head -1)"; }
run 30 "$S30" & sleep 20; run 60 "$S60" & wait
note done
