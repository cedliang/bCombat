# Shared by the run scripts of claude/harness_speed (sourced, bash).
# ROOT is the main checkout. HS_WORKTREE and HS_DIR name the checkout with the runners and the folder for logs, by default
# those of the study. The scripts of its first round set ROUND=1.
ROOT=${BCOMBAT_ROOT:-$(dirname "$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --path-format=absolute --git-common-dir)")}
if [ "${ROUND:-2}" -eq 1 ]; then
  W=$ROOT/${HS_WORKTREE:-.claude/worktrees/agent-aa25ea32e0e6c4349}; L=$W/${HS_DIR:-tmp/hs}/logs; F=$W/${HS_DIR:-tmp/hs}/timings_frozen.json
else
  W=$ROOT/${HS_WORKTREE:-.claude/worktrees/agent-a12b3f0a2bfc5afdd}; L=$W/${HS_DIR:-tmp/hs2}/logs; F=$W/${HS_DIR:-tmp/hs2}/timings_frozen.json
fi
note() { echo "$(date +%FT%T) [$TAG] $*" | tee -a "$L/$TAG.notes"; }
# Which other runs were on the machine, for the record.
sharing() { python3 "$ROOT/tools/arma_queue.py" status --json | python3 -I -c '
import collections, json, sys
held = collections.Counter()
for t in json.load(sys.stdin)["held"]: held[(t["label"] or "?")[:60]] += t["processes"] * (not t["inside"])
print("; ".join(f"{n} {label}" for label, n in held.items() if n) or "none")'
}
# One-minute check that the step observer works in Arma before a run relies on it. Runs once; later runs read the marker.
trace_flag() {
  ( flock -x 9
    if [ ! -f "$L/trace.ok" ] && [ ! -f "$L/trace.bad" ]; then
      cd "$W/tmp/runner2" && python3 tools/run_tests.py --no-build -j 1 -k test_degradation,test_hop_motion --idle-fps 60 --step-trace \
        --save-log "$L/trace_smoke.rpt" > "$L/trace_smoke.out" 2>&1
      if [ $? -eq 0 ] && grep -q "STEPS test_hop_motion" "$L/trace_smoke.rpt"; then touch "$L/trace.ok"; else touch "$L/trace.bad"; fi
    fi ) 9>"$L/trace.lock"
  [ -f "$L/trace.ok" ] && echo --step-trace || echo ""
}
