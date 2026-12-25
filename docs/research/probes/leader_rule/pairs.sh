#!/bin/sh
# The panel of pairs.sqf, 12 pairs or 6 squads a mission.   pairs.sh REF OUT
here=$(dirname "$0")
run() { # name arm scene size event missions options...
	name=$1; set="LR_arm='$2';LR_dev=true;LR_scene='$3';LR_size=$4;LR_event='$5';"; n=$6; shift 6
	python3 "$here/../moving_start/start/run.py" "$here/pairs.sqf" "$n" "$@" --jobs 3 --ref "$REF" --set "$set" --out "$OUT/$name" || exit 1
}
REF=$1; OUT=$2
for fps in 60 30; do
	for scene in march combat halt; do
		for arm in rule own bare; do run "$scene-$arm" "$arm" "$scene" 2 none 3 --fps $fps; done
	done
	for arm in rule own; do run "six-$arm" "$arm" march 6 none 3 --fps $fps; done
	for event in move stop squad follow; do
		for arm in rule own; do run "$event-$arm" "$arm" march 2 $event 1 --fps $fps; done
	done
done
for arm in rule own; do run "client-$arm" "$arm" march 2 none 3 --fps 30 --hc; done
