#!/bin/sh
# usage: run_case.sh CASE [ARM ...]
# Runs one case of the fire-effect study, both arms at once unless arms are named, from the repository root:
#   tmp/overnight/arma_run.sh small docs/research/probes/fire_effect/cases/run_case.sh A1
# Parameters come from cases/CASE-ARM.txt; logs go to tmp/fe/CASE-ARM.rpt and .out. K60 runs the server at 60 frames a second.
set -u
case_name=$1; shift
[ $# -gt 0 ] || set -- bcombat native
here=$(dirname "$0")
mkdir -p tmp/fe
case $case_name in
	A1) timeout=2100 ;; B1) timeout=2400 ;; K60) timeout=1800 ;; F1) timeout=1500 ;; F2) timeout=900 ;; *) timeout=900 ;;
esac
extra=""
[ "$case_name" = K60 ] && extra="--server-fps 60"
pids=""
for arm in "$@"; do
	# shellcheck disable=SC2086
	python3 "$here/../run.py" "$arm" batch.sqf --case "$case_name" $extra --params "$(cat "$here/$case_name-$arm.txt")" \
		--timeout "$timeout" --log "tmp/fe/$case_name-$arm.rpt" > "tmp/fe/$case_name-$arm.out" 2>&1 &
	pids="$pids $!"
done
rc=0
for p in $pids; do wait "$p" || rc=1; done
exit $rc
