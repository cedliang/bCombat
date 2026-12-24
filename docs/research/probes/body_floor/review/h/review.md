# H · Firing during a crouched stride

**50 of 52 timing cells reproduced.** All 412 shots across 192 driven contact lanes came in a stop animation. A native move yielded one additional tactical-stride shot.

I ran `python3 docs/research/probes/body_floor/h/run.py` on clean `2affeaf`. My independent recount of the fresh callbacks matched all 52 reader rows. [Comparison](comparison.tsv) gives counts, medians and extrema from FIREWEAPON release, in mission seconds. Missing shots contribute no time.

I chose tolerances before reading results. Attempts, 0/16, 16/16 and same-frame controls must match exactly. Intermediate counts may vary by two lanes. Other medians require overlapping ranges and a difference ≤0.100 s (three nominal frames at 30). The last column separately flags seven extrema shifting >0.100 s. These are descriptive checks. Lanes share frames in one mission per build and cap. Pairs below give 30 then 60.

## Native doMove

- **Mrun reproduced**, 0/16 at both caps. All 32 had MOVE at cue, but only 3/16 and 4/16 met gait, speed and progress criteria then, 15/16 and 14/16 at or after cue. At 30 lane 15 reached Mrun at 5.274 s from issue with only 0.398 m gain. At 60 lanes 35 and 65 never advanced. Lane 0 fired in Mrun at 1.592 s with zero speed and gain, showing why animation alone misleads.
- **Mwlk missed at 30**, 7/16 at 3.421 [3.032–3.936] versus 7/16 at 3.246 [3.028–4.087]. **Reproduced at 60**, 5/16 at 3.249 [3.034–3.404] versus 6/16 at 3.283 [3.114–3.374]. All 17 qualifying bullets came 9.686–10.155 m north. Three late callbacks lacked the +0.32 s sample. Relaxing that check adds lane 35 at 30 and lane 40 at 60. Lane 60 at 30 already qualified. Both anywhere medians reproduced (0.099 and 0.1215), 11/16 first shots before 0.5 m at each cap.
- **Additional native Mtac result** outside the 52 rows. I counted the first MX bullet per lane in `amovpknlmtacsraswrfldf`, crouched, north speed >1 m/s, gain ≥0.5 m, progress >0.1 m each side at ±0.32 s and bullet speed >100 m/s. At 30 lane 40 qualified, 1/16 at 3.467 [3.467–3.467], gain 9.267 m, speed 2.710 m/s, progress 1.150 and 0.647 m, bullet 802.757 m/s. At 60 there were 0/16 and no time. The reader tests only native Mrun and Mwlk. This isolated event near the endpoint leaves the driven result intact.

## Driven and static controls

- **Trigger contrast reproduced.** Each cap gave plain Mtac 16/16 at 0 [0–0], all 32 bullets at 802.198–802.288 m/s, north speed 2.274 m/s, ≥0.4548 m gained each side. Mrun gave 0/16 per cap and build at about 2.93 m/s. Static trigger and duplicate each gave 16/16 at 0 [0–0] in every mission. One pulse without an enemy tests discharge only.
- **In-stride contact reproduced**, 0/16 for each driven gait and command at each cap. All 192 eventually fired. **First shot anywhere missed** for plain Mrun auto at 30, 3.8000 [3.519–3.916] versus 3.6965 [3.523–3.916], +0.1035 s. All other medians reproduced, including autonomous hops at 3.640/3.631 and loaded static at 0.100/0.098.
- **Release reproduced.** All 192 plain drives braked and 96/96 hops reported arrival. All 288 ended below 0.25 m/s absolute north speed outside their stride. MOVE was off at driven cues. TARGET and AUTOTARGET were on for plain, off for hops. All three returned on hops. Comparing time saved is unsupported. Plain Mtac reached the time limit at braking and ended 9.18–10.23 m ahead versus Mrun 11.00–11.60 m. Loading hops changes both executor and targeting locks.

## Fixture checks

All four dedicated probes passed on 2.22.154089, plain then `58724f7` with CBA 3.20.0.261124, 1,250 m detail, no players. Actual fps 30.06/62.00 and 30.02/62.01. Each logged the startup content notice and two animation warnings, zero harness script diagnostics. All five configuration pairs matched each time (weapon locks 1/1 for Mrun, 0/0 for Mtac and crouched stop).

All 480 expected lanes appeared once with 30 MX rounds and FIREWEAPON disabled. All 256 contact lanes showed knowledge 4 and visibility 1 before issue. The 224 trigger lanes preceded contact. All 1,059 callbacks were local rifle bullets with matching magazine debits. No pre-cue shots, foreign assignments or exclusions. Assignment is logged before doFire, so acceptance in YELLOW remains unknown. The logs retain progress around shots but omit full tracks. Extend the follow-up window for late events and count native Mtac explicitly.
