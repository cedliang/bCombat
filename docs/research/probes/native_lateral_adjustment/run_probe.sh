#!/usr/bin/env bash
# Usage: docs/research/probes/native_lateral_adjustment/run_probe.sh <probe.sqf> <log name> [repeat] [extra run_tests args...]
# Temporarily installs a probe as tests/test_lean_probe.sqf, runs it on the
# current build without rebuilding, then restores the mission files.
set -euo pipefail
root="$(cd "$(dirname "$0")/../../../.." && pwd)"
probe="$1"; name="$2"; repeat="${3:-1}"; shift 3 || true
vr="$root/tools/test_harness/bcombat_test.VR"
cp "$probe" "$vr/tests/test_lean_probe.sqf"
cp "$vr/initServer.sqf" "$root/tmp/initServer.sqf.bak"
python3 - "$vr/initServer.sqf" <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
anchor = '\t["test_edge_response", "tests\\test_edge_response.sqf"],\n'
assert anchor in s
s = s.replace(anchor, anchor + '\t["test_lean_probe", "tests\\test_lean_probe.sqf"],\n', 1)
open(p, 'w').write(s)
EOF
mkdir -p "$root/tmp/logs"
set +e
( cd "$root" && python3 tools/run_tests.py --no-build -k test_lean_probe --repeat "$repeat" --timeout 900 --save-log "$root/tmp/logs/$name.rpt" "$@" ) > "$root/tmp/logs/$name.log" 2>&1
rc=$?
set -e
cp "$root/tmp/initServer.sqf.bak" "$vr/initServer.sqf"
rm -f "$vr/tests/test_lean_probe.sqf"
tail -5 "$root/tmp/logs/$name.log"
exit $rc
