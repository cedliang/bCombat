# E · Wounded movement, independent replay

**109/116 timing medians reproduced.** All six leg-wound gaits worked. The raised crouched limp was fastest over 2 m. The largest apparent gain from driving a limp disappeared.

I ran `python3 docs/research/probes/body_floor/e/run.py` at `ed0623d`. Four fresh server missions passed, with zero harness script diagnostics and the same pre-mission Linux content notice in each. Arma 2.22.154089 ran at 62.08 and 30.10 fps plain, 62.06 and 30.11 with CBA 3.20.0.261124 and `58724f7`. Mission/real time was at least 0.99993. Loaded settings showed distance 1250, hops and cover enabled.

## Counts and method

I independently matched 960 distinct trial keys to 960 animation paths, checked the lanes, stance, direction, two damage readings at both ends, life state, unscheduled local issue, local survival, orders, crossing gait and stop criteria. Every timing and auxiliary row recounted from the fresh logs matched the script. The original tables contain all 116 timing and 48 detail rows and agree with all 18 published comparisons. Original individual trials were unavailable.

All 960 soldiers crossed both distances. All 560 issued moves showed MOVE at both crossings. All 240 loaded requests logged exactly one doMove with a wounded hop refusal. All 720 plain starts qualified. Loaded starts already idle at issue changed from 11 to 9, leaving 231/240. In order of leg upright, leg crouched, leg prone, both, body, cut, valid counts out of 20 were

| Cap | Original | Replay |
| --- | --- | --- |
| 60 | 19, 20, 20, 20, 19, 20 | 19, 20, 19, 20, 20, 19 |
| 30 | 20, 18, 20, 16, 20, 17 | 18, 17, 20, 20, 19, 20 |

[Per-cell comparison](comparison.tsv) gives both medians, extrema and counts. I set the timing criterion before replay. Require 20 attempts, at least 16 valid and an absolute median change no larger than the greatest of 0.050 s, two nominal frames and 5% of the original median. I applied the same numerical rule to signed gaps using their absolute original size. These tolerances describe agreement across missions. Each condition shares five batches of server frames. A change in valid count is flagged separately in 16 rows. With the same tolerance, 6 minima and 25 maxima varied beyond it. Auxiliary figures and post-issue idle splits appear on the 2 m rows. The all-start median includes even starts already idle at issue.

## Timing and controls

Arma reproduced 16/16 at each crossing. Driven motion reproduced 19/20 at 0.5 m, 20/20 at 2 m and 20/20 stop medians. Loaded movement reproduced 8/12 and 10/12 respectively. All seven exceptions follow, in seconds.

| Cap | Arm and wound | Endpoint | Original | Replay |
| --- | --- | --- | ---: | ---: |
| 60 | Driven cut | 0.5 m | 0.854 | 0.7955 |
| 60 | Loaded both | 0.5 m | 0.843 | 0.781 |
| 60 | Loaded body | 0.5 m | 0.677 | 0.619 |
| 60 | Loaded body | 2 m | 1.079 | 1.0155 |
| 30 | Loaded leg crouched | 0.5 m | 0.680 | 0.597 |
| 30 | Loaded both | 0.5 m | 1.3425 | 0.810 |
| 30 | Loaded both | 2 m | 2.770 | 2.2035 |

- **Discrimination reproduced.** At 60/30, plain healthy took 0.8125/0.830 s. Leg damage 0.49 took 0.822/0.830 s with Meva in 40/40. At 0.50 it took 2.007/2.0385 s with Mlimp in 40/40. The driven upright leg duplicate took 1.968/1.9945 s beside 1.984/2.0065 for the original lane. Overall damage 0.70 with legs reset gave Meva in all 80 native and loaded attempts despite every loaded refusal. Only plain Arma received the below-threshold control.
- **Idle varied.** Among qualified starts, post-issue idle before crossing changed from 30 to 35 in plain doMove, 59 to 48 loaded and stayed zero driven. Loaded both at 30 changed from 8/16 to 6/20, with replay medians of 3.2895 s idle and 2.1735 s otherwise. At 60 it changed from 5/20 to 4/20, medians 3.2805 and 2.1665. The split is observational.
- **One self-heal flag versus zero.** Plain both at 60, trial 14, showed MOVE at both crossings and HEAL SELF at the final observation. The exact onset is unavailable. Excluding it moves medians from 0.858/2.255 to 0.850/2.247 s without changing the verdicts.

## Gaps, speeds and stops

**13/18 loaded minus driven gaps reproduced numerically.** Five missed tolerance. At 60, upright raised changed +0.0015 → +0.0800 s, cut −0.0295 → +0.0240 and both +0.0350 → −0.0320. At 30, crouched raised changed +0.1125 → +0.0260 and both +0.5485 → −0.0195. Three more reversed sign within tolerance at 30, upright raised −0.0010 → +0.0010, cut +0.0655 → −0.0010 and body −0.0015 → +0.0050. The 0.70 leg crouched raised medians were 1.791/1.795 s versus 3.5885/3.603 ordinary crawl and 5.488/5.517 injured crawl.

All 48 speed medians agreed within 5%, all 20 median slides within 0.02 m and all 12 median order delays within one nominal frame plus 1 ms. All 400 driven crossings showed the requested gait and passed the stop rule. Largest reverse step was 0.0308 m. Raised upright leg slide was 0.2515–0.4844 m. Five slide maxima changed by over 0.02 m.

| Cap | Gait | Original max m | Replay max m |
| --- | --- | ---: | ---: |
| 60 | Upright lowered | 0.9683 | 0.7271 |
| 60 | Cut | 0.2515 | 0.4844 |
| 30 | Upright raised duplicate | 0.4842 | 0.2515 |
| 30 | Crouched raised | 0.2876 | 0.5537 |
| 30 | Body run | 0.7373 | 1.4198 |

The 2 m measure is radial. All 80 plain and loaded “both” doMoves reached that mark at 1.9658–1.9675 m north, inside the stated tolerance. The driven body run could already be 2.5143 m north when braking and finish at 3.9341 m. The quiet interval is computed by the probe. The log lacks individual frame velocities for a second reconstruction. A matched stop, an intervening order and a remote observer would test hand-back.

The four original frequency products round correctly using the stated 495/4481. This replay cannot establish that frequency or mortality. Applying the same hypothetical arithmetic to the replay puts upright raised and body at 0.0088 and 0.0043 s per run at 60, crouched raised and body at 0.0029 and 0.0006 at 30. The ranking changed. Real wounded cover decisions and survival remain unmeasured here.
