#!/bin/sh
# fight.sh REF SCENARIOS [BENCH WORLD]: whole 24 against 24 fights with fight_watch.sqf, the same build REF on both sides, so every
# fight counts. Run from the repository root through the queue (heavy). It works in a clone under tmp/, so the
# working tree stays as it is while other runs read it.
set -e
H=$(cd "$(dirname "$0")" && pwd)
C=tmp/fight_clone
[ -d "$C" ] || git clone -q --local . "$C"
cd "$C"
git fetch -q origin
git checkout -q --detach "$1"
git checkout -q -- .
B=${3:-bench_teamfight}
M=tools/test_harness/bcombat_test.VR/bench
cp "$H/fight_watch.sqf" "$M/fight_watch.sqf"
sed -i '1i call compile preprocessFileLineNumbers "bench\\fight_watch.sqf";' "$M/$B.sqf"
exec python3 tools/run_tests.py ab --base "$1" --head "$1" -k "$B" --world "${4:-VR}" --scenario "$2" -j 4
