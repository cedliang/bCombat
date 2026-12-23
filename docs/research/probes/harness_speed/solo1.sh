#!/bin/bash
# Solo run 1 of claude/harness_speed after the host's memory upgrade: the machine itself, nothing else running.
# 1. Boot wall time and CPU at 1, 4, 8, 12 and 16 simultaneous launches.
# 2. The 24 against 24 panel, same build, four servers at once at idle caps 60 and 30: CPU and memory per server.
# 3. The panel at 60 with sixteen servers at once: do frame rates and step tails hold under load?
# 4. Cold full runs at the automatic worker count: written plan, then the default plan (frozen timing cache).
set -u
TAG=solo1; source "$(dirname "$0")/common.sh"
cd "$W/tmp/runner2" || exit 2
note "start at $(git rev-parse --short HEAD) uptime $(cut -d' ' -f1 /proc/uptime); sharing: $(sharing)"
note "$(free -m | sed -n 2,3p | tr -s ' ' | tr '\n' ';') nproc $(nproc) kernel $(uname -r) $(cd "$W/tools" && python3 -c 'from harness_scheduler import *; h=Capacity(*resources()); print("live",h.live,"automatic",h.automatic)')"
python3 -I "$W/tmp/hs2/py/load_sampler.py" 2400 > "$L/solo1_load.tsv" 2>/dev/null & S1=$!
python3 -I "$W/docs/research/probes/time_acceleration/host_cpu.py" --seconds 2400 --interval 0.25 > "$L/solo1_host.tsv" & S2=$!

for n in 1 4 8 12 16; do
  note "sweep $n start uptime $(cut -d' ' -f1 /proc/uptime)"
  python3 tools/run_tests.py --no-build -k test_degradation --repeat $n --timeout 400 > "$L/s1_sweep$n.out" 2>&1
  note "sweep $n rc=$? uptime $(cut -d' ' -f1 /proc/uptime)"
  sleep 5
done

SC=broken_ground_24v24_w,broken_ground_24v24_e
panel() {  # label, cap, repeats, servers
  note "panel $1 start uptime $(cut -d' ' -f1 /proc/uptime)"
  ( cd "$W/tmp/runner" && python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_teamfight --scenario $SC \
      --repeat "$3" -j "$4" --fresh-missions --idle-fps "$2" > "$L/s1_$1.out" 2>&1 )
  note "panel $1 rc=$? $(grep -o 'ab1-[0-9a-f]*' "$L/s1_$1.out" | head -1) uptime $(cut -d' ' -f1 /proc/uptime)"
  sleep 3
}
panel pilot60 60 1 4
panel pilot30 30 1 4
panel load60x16 60 4 16

full() {  # label, args
  rm -f .hemttout/test/timings.history.json; mkdir -p .hemttout/test; cp "$F" .hemttout/test/timings.json
  note "full $1 start uptime $(cut -d' ' -f1 /proc/uptime) avail $(awk '/MemAvailable/{printf "%.1f", $2/1048576}' /proc/meminfo) GiB"
  python3 tools/run_tests.py --no-build --hc "${@:2}" --save-log "$L/s1_$1.rpt" > "$L/s1_$1.out" 2>&1
  note "full $1 rc=$? $(grep -m1 '^Verdict' "$L/s1_$1.out") $(grep -m1 '^Elapsed' "$L/s1_$1.out")"
}
full fixed_auto -j auto --fixed-shards
full lpt_auto -j auto
cp "$F" .hemttout/test/timings.json
kill $S1 $S2 2>/dev/null
note "done"
