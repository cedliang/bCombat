# B · Independent replay of leaving idle

At `69ac534` I ran `python3 docs/research/probes/body_floor/b/run.py` once through the small queue. Plain came first. The four loaded missions used CBA 3.20.0.261124 and bCombat `58724f7` with detail distance 1,250 m and direct hops on. Linux x64 Stable 2.22.154089, no human observers.

**Decision rule.** Require matching valid and attempted counts, overlapping observed ranges and absolute median changes at most 0.10 s for starts or 0.20 s for contact. SAFE onset must remain absent. Apply the same time margins to differences of medians, require the same sign for rank and allow 1 fps for measured rates. Require exact invariant counts. Allow 15 percentage points for prone, sustained raised pose and native prepared crouch gait shares. These are descriptive replay tolerances. Each owner and cap has just one mission per build, with shared stimuli, repeated endpoints and different numbers of movers (192 plain, 96 loaded).

I reconstructed the fresh timings and counts independently by trial ID. All 1,152 moves and 512 observers occurred exactly once in their assigned rows. Both crossings came from the same move. The fresh summaries agreed with the recount. The original tables and representative figures agreed arithmetically. Only summaries were available for the original run.

## Representative server at cap 60

Fresh medians in mission seconds. All starts had 24/24 crossings per distance. All AWARE timings had 16/16 observations per cell. Gap is the idle hop median minus the ready direct median.

| Figure | Ready direct | Idle native | Idle hop | Original → fresh gap | Verdict |
| --- | ---: | ---: | ---: | ---: | --- |
| Upright 0.5 m | 0.407 | 1.209 | 1.168 | 0.788 → 0.761 | Reproduced |
| Upright 2 m | 0.808 | 1.607 | 1.571 | 0.788 → 0.763 | Reproduced |
| Crouched 0.5 m | 0.984 | 1.776 | 1.787 | 0.811 → 0.803 | Reproduced |
| Crouched 2 m | 1.388 | 2.177 | 2.1925 | 0.8065 → 0.8045 | Reproduced |

The 0.5 m calibrations reproduced. Ready hops took 0.394 upright and 0.984 crouched. Idle direct starts took 1.209 and 1.776.

| Figure | Plain, original → fresh | Loaded, original → fresh | Verdict |
| --- | ---: | ---: | --- |
| Open idle onset | 0.857 → 0.870 | 0.942 → 0.865 | Both reproduced |
| Open exit | 0.907 → 0.9125 | 1.2765 → 1.162 | Both reproduced |
| Screened exit | 1.148 → 1.0095 | 1.187 → 0.849 | Only plain reproduced |
| Screened exit with prompt | 0.552 → 0.620 | 0.5895 → 0.600 | Both reproduced |
| Earlier exit with prompt | 0.596 → 0.3895 | 0.5975 → 0.249 | Neither magnitude reproduced |

## All caps and owners

- [Timings](comparison.tsv) reproduced in 142/152 cells. Six movement misses involved both endpoints. At 30 on HC the prepared native crouch order rose from 0.5455/1.1405 to 2.021/2.420. Upright first strides fell from 13 to 10 of 24, crossing the median. Those ten reached 0.5 m in 0.233–0.399 s, the 14 starting crouched in 2.021–2.221 s. At 60 on HC idle upright direct and native starts were 0.106–0.123 s faster. The four contact misses were unprompted exits, plain HC 30 open and screened, loaded server 30 open and 60 screened. All nonempty ranges overlapped. In total, 90/96 movement cells and 52/56 contact cells reproduced.
- [Differences](contrasts.tsv) reproduced for all 32 within-method idle penalties (0.694–0.8455 s). The mixed gap reproduced in 14/16, missing upright HC 60 twice. Same-pose hop minus direct reproduced in 27/32, missing all four upright HC 60 comparisons and idle crouched 2 m on HC 30. The prompt led in all eight comparisons by 0.249–0.6625 s. Only four magnitudes reproduced, missing both builds on server 60 and HC 30.
- **Idle frequency reproduced across missions. The gap ranking repeated only on server 60.** Per build 192/192 AWARE men were idle after 4.011–4.773 s at rest. All 64 SAFE men per build had rifles lowered, leaving eight blank onset cells (128 observations) and no eligible SAFE exits. Late idle was 0/192 per build, hence both weighted gaps went to zero. At opening the crouched 0.803 led 0.761 upright. Server 30 tied, HC 30 favoured crouched by 0.001 and HC 60 favoured upright by 0.023.
- [Counts](counts.tsv) reproduced in 75/80 rows. All five misses concern sustained raised pose in SAFE controls. AWARE men ended prone in 155/192 plain and 153/192 loaded (original 158 and 150), the rest kneeling. Behind the screen, sustained raised pose occurred in 31/64 and 35/64 without prompting (original 29 and 32), 20/64 and 27/64 with it (original 20 and 25).
- **Execution reproduced.** All direct and hop runs showed the exact requested first run state. Native crouch started upright in 79/96 prepared requests (original 81) and 0/96 idle. All 384 hops reported arrival within 0.892 m. Direct braking at the 2 m sample left 2.254–3.204 m. All 1,152 ended idle and stationary with MOVE, TARGET and AUTOTARGET on and forced speed −1.
- [Frame rates](frames.tsv) reproduced within 0.15 fps of the originals. All eight focused missions passed with zero script diagnostics. Each had one pre-mission content notice and two engine animation loop warnings per process.

## What the probe distinguishes

Every mover remained local and alive through sampling and started standing at rest in the specified state. Goals were 6 m along facing. At first net crossings, progress toward goal was 0.519–0.975 and 2.046–2.485 m. The ready `switchMove` skips preparation. The clock starts after the dry probe. This measures a body-state difference under fixed orders, with coarse position samples.

Every observer had zero prior knowledge, positive knowledge through sampling and final knowledge 4. VIEW was 1 open and 0 screened at both checks. The screen was sampled only at the ends. All contact rows shared enemy creation and reveal. The prompted row also differed in distance from the screen. No untreated row isolates reveal, and first exit can be another transition. The late flag starts at 3 s and runs until handler removal after a scheduled sleep, with final readings at 7.017–7.063 s. A clean final snapshot cannot exclude transient errors.

No run followed the prompt in this experiment. To measure realizable savings, alternate the prompt on matched screened lanes and issue the same timed run after short delays. Field frequency needs the actual pre-order animation at cover requests.
