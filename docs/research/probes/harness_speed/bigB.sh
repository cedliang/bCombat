#!/bin/bash
# Big run B of claude/harness_speed: the standard check, ab --base 9dcc7c4 --head . -k bench_steady_travel -j 4,
# from the branch's final code tip and from the base, side by side. plan.json and the digests must match.
set -u
TAG=bigB; ROUND=1; source "$(dirname "$0")/common.sh"
note "start; sharing: $(sharing)"
( cd "$W/tmp/runner3" && python3 tools/run_tests.py ab --base 9dcc7c4 --head . -k bench_steady_travel -j 4 > "$L/bB_branch.out" 2>&1; rc=$?; \
  note "ab from branch $(git rev-parse --short HEAD) rc=$rc $(grep -o 'ab1-[0-9a-f]*' "$L/bB_branch.out" | head -1)" ) &
sleep 20
( cd "$W/tmp/base_runner" && python3 tools/run_tests.py ab --base 9dcc7c4 --head . -k bench_steady_travel -j 4 > "$L/bB_base.out" 2>&1; rc=$?; \
  note "ab from base $(git rev-parse --short HEAD) rc=$rc $(grep -o 'ab1-[0-9a-f]*' "$L/bB_base.out" | head -1)" ) &
wait
note "done"
