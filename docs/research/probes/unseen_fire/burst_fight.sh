#!/bin/sh
# burst_fight.sh REF BENCH SCENARIOS REPEATS [JOBS]: a benchmark with burst_watch.sqf executed first and the shipped
# burst lengths, the same build REF on both sides, so every fight counts. Run from the repository root through the
# queue. It works in a clone under tmp/, so the working tree stays as it is while other runs read it. BENCH is
# bench_teamfight, or bench_first_contact, which it takes from claude/first_contact_review.
set -e
H=$(cd "$(dirname "$0")" && pwd)
ROOT=$PWD
C=tmp/clone_$2
[ -d "$C" ] || git clone -q --local . "$C"
cd "$C"
git fetch -q "$ROOT" "$1" 2>/dev/null || git fetch -q origin
git checkout -q --detach "$1"
git checkout -q -- .
FC=fe3461f1c21fb426eb1251f1c92da97b1443c6ab
T=tools/test_harness/bcombat_test.VR
if [ "$2" = bench_first_contact ]; then
	git -C "$ROOT" show "$FC:$T/bench/$2.sqf" > "$T/bench/$2.sqf"
	git -C "$ROOT" diff "origin/master...$FC" -- "$T/initServer.sqf" | git apply
	# The scenario filter goes by substring: keep cover_80_lethal from bringing the variants without bCombat or cover.
	sed -i -E 's/_lethal_(bare|nocover)"/_other_\1"/' "$T/bench/$2.sqf"
fi
cp "$H/burst_watch.sqf" "$T/bench/burst_watch.sqf"
sed -i '1i bcombat_suppressive_fire_duration = [1.5, 4]; call compile preprocessFileLineNumbers "bench\\burst_watch.sqf";' "$T/bench/$2.sqf"
exec python3 tools/run_tests.py ab --base "$1" --head "$1" -k "$2" --scenario "$3" --repeat "$4" --fresh-missions -j "${5:-4}"
