# Could the soldier see out by rising at release?

[Departure study](../../../cover_departures.md) · [Parent fixture](../README.md) · Coordinator check on v1.27.1, 17 December 2026

**A nominal firing posture was available at some time limits but at none of the 35 threat-loss releases.** Test a usable opening separately from moving out of blind shelter. A longer STOP or asking every soldier to stand has little support in these cycles.

The [additional read](check.sqf) runs inside the existing journal callback when [task_rejoin](../../../../../addons/main/lib/task.sqf) has selected release and before it issues the return. No decision input, command, new cooldown or change to posture. It inspects the current [initiative target](../../../../../addons/main/lib/initiative.sqf) and separately the original cover threat. It tests the current eye and the first permitted nominal stance with VIEW and a clear muzzle line to each **perceived** point. Use the standard hard-ray and stance checks over the full line. No ray to the actual target. The original threat can have stale geometry. Eligibility for an initiative task, ammunition, friendly lanes, real pose changes, target motion and ensuing participation are left unmeasured. A clear line is a possibility. A failed test can miss a real opening as shown in the [position study](../../../position_value.md).

Eight fresh Free missions, 12 soldiers each, four per barrier layout. Same dependencies and [within-ten-second sequence](../../../cover_departures.md#from-shelter-to-the-next-trip) as the parent study. The journal is slightly heavier. No claims about runtime or frequency. Score actual releases from holds before 62 s. Include assignments with no release. One higher-barrier mission had none.

| Event | Releases | Initiative focus with point | Current eye clear to focus | Nominal stance clear to focus | Nominal stance clear to original threat |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 65 | 58 | 9 | 13 | 11 |
| Threat lost | 35 | 31 | 0 | 0 | 0 |
| Maximum hold reached | 24 | 21 | 7 | 9 | 8 |
| Movement, pressure and new claim | 21 | 19 | 4 | 4 | 4 |
| Same sequence after threat loss | 13 | 12 | 0 | 0 | 0 |

The last two rows overlap the earlier rows. Seven of the 13 nominal openings at release first cleared at Up for a soldier below standing, four of those at the cap. All 13 were in the lower layout. Having a focus at threat loss is possible because [the initiative clock](../../../../../addons/main/lib/initiative.sqf) can run to 30 s while ordinary cover freshness runs to 10 s. Do not refresh sight from a danger clock or authorise fire from this diagnostic.

## Replay

Use the parent launcher's environment with the original `3eaebab` gameplay and harness. The [adapter](probe.py) adds the read in memory. The [reader](review.py) rechecks input hashes, journal integrity, both sets of four repeats and event pairing. The pilot (`3f43a5b82823`, excluded) and both batches passed without harness script diagnostics. The probe ran alongside other studies with the v1.27.1 PBO and a snapshot of the parent overlay matching the delivered sources. The saved overlay digests, including the extra read, must match on replay.

```sh
p=docs/research/probes/cover_departures/exit
out=$(mktemp -d)
python3 -B "$p/probe.py" "$out" free --repeat 4 -j 4
python3 -B "$p/probe.py" "$out" free --repeat 4 -j 4 --opening
python3 -B "$p/review.py" "$out"
```

For offline replay use `tmp/cover_synthesis/exit_runs` in place of `$out` on the last line. Higher barriers ran as `643280135d87`, lower as `fe6ba1671eb0`. Do not pool these with the 30 main missions.
