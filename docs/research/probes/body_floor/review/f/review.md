# F independent replay at a3abeb7

**Sprint speed at 60, median slide and the two-point step test reproduced.** At 30 fps one of 16 crouched sprints slid 2.854 m and stopped at 10.767 m. Original maxima were 1.919 and 9.832 m.

Four focused missions passed on Arma 2.22.154089. Original → fresh observed fps were 30.15 → 30.11 and 62.03 → 62.10 plain, 30.08 → 30.11 and 62.16 → 62.08 loaded. Each had the pre-mission Linux content notice and two animation configuration warnings, with no script diagnostics.

| Check | Reproduced | Exceptions |
| --- | --- | --- |
| [Counts](counts.tsv) | 82/82 checks, 642/642 cell denominators | No missing or duplicate trials, no exclusions |
| Times | 176/188 medians and 42/42 missed endpoints | 7 state entries, 3 half-metres, upright Mrun to 2 m at 60, crouched hop to rest at 30 |
| Motion and cost | 391/412 medians | 10 position, 8 stamina or fatigue, 2 foot increments, 1 speed |
| Both extrema within tolerance | 119/188 times, 369/412 motion | 69 and 43 ranges moved. Native upright maximum to 2 m at 60 rose from 1.033 to 1.869 s |
| Contrasts | 32/38 | Six magnitude changes. No directional contrast reversed |

I independently grouped the 832 trial records by command, gait, stance, brake, wall and cap, checked 16 distinct trial IDs each and recovered all 642 fresh cells. All subjects were local and alive, entered the expected state and ended with MOVE enabled and speed released. All 64 hops arrived. All 352 unobstructed trials stopped in stance, showed no reverse travel and recovered stamina by three seconds.

## Movement and stamina

Fresh medians at the 60 fps cap, 16/16 each. The clock uses net displacement. One native prone crossing at 30 was only 1.990 m north.

| Direct gait | To 2 m (s) | m/s | Slide (m) | Brake (s) | Peak spent | Peak fatigue | Spent +1 s |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Upright Mrun | 0.910 | 3.937 | 0.849 | 0.596 | 0.220 | 0.0070 | 0 |
| Upright Meva | 0.790 | 5.075 | 1.091 | 0.600 | 1.720 | 0.0546 | 0.670 |
| Crouched Mrun | 1.153 | 2.943 | 0.634 | 0.5965 | 0.286 | 0.0091 | 0 |
| Crouched Meva | 1.000 | 4.298 | 1.919 | 1.001 | 1.491 | 0.0471 | 0.858 |
| Prone Mrun | 3.653 | 0.625 | 0.187 | 0.608 | 0.524 | 0.0166 | 0 |
| Prone Mspr | 3.160 | 0.761 | 0.229 | 0.596 | 0.432 | 0.0137 | 0 |
| Prone Meva | 1.995 | 1.334 | 0.400 | 0.602 | 2.610 | 0.0827 | 1.558 |

Native upright and prone orders reached 2 m in 0.934 and 2.099 s at 60. Upright and crouched hops took 0.920 and 1.057 s. Relative to those hops, upright Meva gained 0.0815/0.130 s at 30/60, crouched Meva 0.096/0.057 s. All four gaps passed. Upright Mrun beat direct Meva by 0.033 s at 30 and trailed by 0.120 s at 60. A reliable gait-only start advantage remains unproven. All 32 native upright orders and all 32 direct crouched sprints passed half a metre before entering Meva.

The [six contrast misses](contrasts.tsv) include crouched speed at 30, three 2 m gaps and two upright stamina differences at 60. Applying the supplied 1,558/4,481 direct-start fraction separately gives 0.028/0.045 s per cover run upright and 0.033/0.020 s crouched at 30/60. Eligible shares by stance remain unknown.

## Step controls

At both caps, both methods landed and cleared both points 16/16 without a wall. At 60 the direct and native medians were 2.021 and 1.989 s. Against actual walls, native GetOver entered the step but stayed in place 192/192. Every direct step landed beyond. Both points cleared 16/16 per cap and height from 0.25 through 0.80 m, 0/16 at 0.95 and 1.20 m. At 0.80 m the 60-cap median was 1.985 s. Ordinary run-through at 1.20 m landed 32/32 with zero clearances.

Closest margins were +0.0966 m at 0.80 and −0.0089 m at 0.95. Step samples spanned up to 0.370 m north. The probe interpolates each foot’s Memory point linearly, assuming fixture and actor origins coincide. Whole-body clearance needs side-on capture. Command type and MOVE status changed together. Cross the two to separate their effects.

## Replay and comparison

I ran `python3 docs/research/probes/body_floor/f/run.py` on dedicated servers without clients. Loaded missions used CBA 3.20.0.261124 and `58724f7` at shipped defaults. Lanes share frames within one mission per arm and cap.

[Cell verdicts](comparison.tsv) require identical counts. Median tolerance is the larger of ¼ original range and a minimum of two cap frames for time, 0.002 for fatigue or 0.05 in other units. The last column separately flags extrema moving beyond the same tolerance.

[Contrasts](contrasts.tsv) require unchanged sign and drift within max(0.05 s, two cap frames) for time or 0.05 otherwise. The no-wall control instead requires the absolute gap within that limit.
