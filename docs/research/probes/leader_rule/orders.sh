#!/bin/sh
# The panel of orders.sqf: 2 moods, 2 squads, 2 moments, and a server at 60 and 30 frames a second and a Headless Client at 30
# that is sent its orders by the server. Two missions of each, 48 in all.
#   orders.sh REF OUT
here=$(dirname "$0")
for mood in AWARE COMBAT; do for squad in march halt; do for when in same later; do
	set="LR_mood='$mood';LR_squad='$squad';LR_when='$when';"
	for kind in "--fps 60" "--fps 30" "--fps 30 --hc"; do
		case "$kind" in *hc) sent=true ;; *) sent=false ;; esac
		# shellcheck disable=SC2086
		python3 "$here/../moving_start/start/run.py" "$here/orders.sqf" 2 $kind --jobs 2 --ref "$1" --set "${set}LR_server=$sent;" --out "$2/$mood-$squad-$when" || exit 1
	done
done; done; done
