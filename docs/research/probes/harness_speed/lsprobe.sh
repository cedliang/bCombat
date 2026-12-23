#!/bin/bash
# Small run: is the client's long-strides setting still off when the test samples it? One server and client at a time,
# in the written plan's order. The probe adds the client's setting to the test's reply (scratch checkout only).
set -u
TAG=lsprobe; source "$(dirname "$0")/common.sh"
cd "$W/tmp/ls_probe" || exit 2
note "start; sharing: $(sharing)"
for i in 1 2 3; do
  python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_long_strides --save-log "$L/lp_$i.rpt" > "$L/lp_$i.out" 2>&1
  note "$i rc=$? HC setting per case: $(grep -ohE 'HCsetting=(true|false)' "$L/lp_$i.out" | cut -d= -f2 | tr '\n' ' ')"
done
note done
