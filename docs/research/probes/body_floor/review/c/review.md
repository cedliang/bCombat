# C independent replay · prone to a forward run

**The direction reproduced in all four settings.** For the first 2 m, starting the rise explicitly beat the admitted hop by 0.0405–0.1120 s crouched and lost 0.0310–0.1280 s upright. Both crouch gains on the headless client shrank. The ordering of the queued upright run and the hop reversed on the 60 server.

I ran `python3 docs/research/probes/body_floor/c/run.py` once at `40d174c` and independently recounted the fresh observations. [All 184 cells](comparison.tsv) give both sets of counts and times in seconds. Before launch I set a tolerance of 0.060 s on the median, rounding up the reported 0.057 s duplicate difference. Counts and blank endpoints had to match exactly. I use the same tolerance for reported gaps and check direction separately. This is a descriptive check. Eighteen soldiers share two or three waves within one mission per condition.

## Timing results

**160/184 cells reproduced**, including all eight 0/18 run and stop failures. All other counts were 18/18. Of 176 timed medians, 152 reproduced. Run entry had 9 exceptions, 0.5 m had 8, 2 m had 7 and braking had none. The largest change was −0.0900 s for the crouched hop to 2 m on 30 HC. All measured ranges overlapped. Minima moved by over 0.060 s in 44 cells and maxima in 33, by as much as 0.699 and 0.210 s respectively, both for native upright on 30 HC.

All 14 medians and four gaps in the 60 server table reproduced. These are the fresh medians. Positive gaps mean the explicit rise was faster.

| Endpoint | Explicit | Native | Hop | Hop minus explicit |
| --- | ---: | ---: | ---: | ---: |
| Crouched run | 0.8960 | 1.3795 | 1.0060 | +0.1100 |
| Crouched 2 m | 1.6950 | 2.1855 | 1.8070 | +0.1120 |
| Upright run | 1.3565 | 1.8140 | 1.4260 | +0.0695 |
| Upright 2 m | 2.1610 | 2.2330 | 2.0330 | −0.1280 |
| Sprint run | 1.3065 | — | — | — |
| Sprint 2 m | 1.9040 | — | — | — |

| Requested cap and owner | Crouched 2 m, original → fresh | Upright 2 m, original → fresh | Fresh queued upright minus explicit, 2 m |
| --- | ---: | ---: | ---: |
| 30 server | +0.0855 → +0.0480 | −0.1460 → −0.1175 | −0.0635 |
| 30 HC | +0.1950 → **+0.0405** | −0.1005 → −0.0965 | −0.1085 |
| 60 server | +0.0825 → +0.1120 | −0.1075 → −0.1280 | −0.1680 |
| 60 HC | +0.1795 → **+0.0910** | −0.0350 → −0.0310 | −0.0900 |

Bold gaps missed tolerance. The crouched run entry gaps on HC also shrank from 0.1835 to 0.0395 s at 30 and 0.1930 to 0.0965 s at 60. Queuing upright beat the explicit rise throughout. On the 60 server it took 1.9930 [1.822–2.114] s, 0.0400 s ahead of the hop after trailing by 0.0165 s originally. At 30 HC the queued upright run also overtook the hop by 0.0120 s while the crouched queue fell behind by 0.0690 s. The same three reversals occurred at run entry.

The duplicate crouch moved the 2 m median by at most 0.0420 s. Starting kneeling saved 0.7685–0.8345 s against the prone queue. Applying the supplied 441/4,481 fraction gives 0.004–0.011 s per cover run against the original 0.008–0.019. The arithmetic checks out. This replay cannot establish that frequency, the 0.37 s context figure or a saving in combat.

## Stimulus and failures

- All eight focused missions passed on 2.22.154089, four plain and four with CBA 3.20.0.261124 and `58724f7`. Each log had one pre-mission content notice and zero harness script diagnostics. In table order, actor fps were 30.12, 30.10, 62.05, 62.14 plain and 30.10, 30.09, 62.04, 62.14 loaded. With HC the server reached 30.15, 62.07 plain and 30.11, 62.14 loaded.
- All 864 starts, 792 prone and 72 kneeling, were local, alive, stationary and facing north with a rifle and the correct ready pose at issue. All had previously drifted into idle. The reset before the clock removes that delay. No missing or duplicate trial keys. All 20 waves matched frame counts, 8,310/8,310, with 5,691 state records. The logged crossings use horizontal distance. The state changes alone cannot reconstruct every frame.
- All 792 run entries matched the full forward rifle animation. All 144 ordinary explicit rises and 144 hops passed directly through their named rise into Mrun. In 72/72 explicit kneeling starts CROUCH already showed with the eyes at 0.380 m. Native Up took the sprint connector 66/72 times versus 68/72 originally. Those 66 crossed 0.5 m before run entry. All 72 reached Meva, so native Up gives a different gait comparison.
- Sprint reached the automatic second clip and Meva 72/72. Explicitly queuing the second clip left all 72 in it, with MOVE off, zero runs and zero brakes. All crossed 2 m by the first frame at or after 6 s. Only 64 had crossed by exactly 6 s. The remaining eight crossed at 6.004–6.016 s, six on 30 server and one on each HC. Continued drift after the order proves no recovery.
- All 648 ordinary direct starts and hops reached the stop state, settled, released and advanced on the fresh order. All 144 hops arrived. All 648 stood by six seconds, while native Middle held crouch 72/72. Direct crouch slid 0.648 m in 71/72 cases, **1.234 m once on 60 HC**, with worst backward step 0.0315 m. Direct upright slid 0.849–1.636 m and sprint 1.091–2.102 m. The sole 7.81 m sprint recurred on 60 HC, changing owner from the server.
- The plain and loaded arms differ in wave size, fixed lane position and controller. The results cover ready starts in open lanes. An interrupted cover move with balanced lanes and equal wave sizes would test whether the small crouch advantage survives. Player appearance, speed and locality transfer remain open.
