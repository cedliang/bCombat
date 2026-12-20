#!/usr/bin/env bash
# Run a list of probe missions with bounded parallelism. Each line of the job file is:
#   CASE MODE CYCLE WINDOW OUTDIR [BUILD]
# BUILD is a Git ref for launch.py --build (default: the pinned baseline).
# Usage: batch.sh JOBFILE [PARALLEL]
# Each mission writes OUTDIR/CASE-MODE-cCYCLE.rpt and is skipped if that log already exists.
set -u
jobs="$1"
par="${2:-3}"
root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
export XDG_DATA_HOME="${XDG_DATA_HOME:-/tmp/hemtt-data-$USER}"
run_one() {
	read -r case mode cycle window out build <<<"$1"
	mkdir -p "$root/$out"
	log="$root/$out/$case-$mode-c$cycle.rpt"
	[ -e "$log" ] && { echo "skip $log"; return 0; }
	cd "$root" || return 1
	python3 -B docs/research/probes/attack_authority_claude/launch.py "$case" --mode "$mode" --cycles "$cycle" \
		--window "$window" --timeout $(( ${window%.*} * 3 + 240 )) --log "$log" ${build:+--build "$build"} >"$log.out" 2>&1
	echo "$? $log"
}
export -f run_one
export root
grep -v '^\s*#' "$jobs" | grep -v '^\s*$' | xargs -P "$par" -I{} bash -c 'run_one "$@"' _ {}
