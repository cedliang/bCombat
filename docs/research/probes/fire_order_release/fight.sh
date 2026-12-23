#!/bin/sh
# fight.sh BASE HEAD BENCH SCENARIOS REPEATS SEED: BASE against HEAD, and at the same moment BASE against itself, in
# fresh missions at the shipped burst lengths (the test mission's own settings force riflemen's bursts to 0.2 s).
# Run from the repository root. It works in a clone under tmp/, so the working tree may change meanwhile.
set -e
ROOT=$PWD
C=tmp/fight_$3
[ -d "$C" ] || git clone -q --local . "$C"
cd "$C"
git fetch -q "$ROOT" "$1" "$2"
git checkout -q --detach "$2"
git checkout -q -- .
sed -i '1i bcombat_suppressive_fire_duration = [1.5, 4];' "tools/test_harness/bcombat_test.VR/bench/$3.sqf"
run() {
	python3 tools/run_tests.py ab --base "$1" --head "$2" -k "$3" --scenario "$4" --repeat "$5" -j 4 \
		--fresh-missions --randomize-order --order-seed "$6" > "$7" 2>&1 || echo "failed: $7"
}
run "$1" "$2" "$3" "$4" "$5" "$6" panel.out & sleep 20
run "$1" "$1" "$3" "$4" "$5" "$(($6 + 1))" control.out &
wait
grep -ho 'ab1-[0-9a-f]*' panel.out | head -1
grep -ho 'ab1-[0-9a-f]*' control.out | head -1
