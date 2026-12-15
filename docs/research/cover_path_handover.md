# Cover path handover

[Research queue](README.md) · 15 December 2026 · [Replay commands and field guide](probes/cover_path_handover/README.md)

## A. Does the old formation destination win?

**No sustained conflict appeared on the opposing order. High confidence for this open eastward route, limited confidence about the cause of the westward stop.** Every eastbound subordinate moved directly away from its old slot. This weakens the hypothesis that a pending formation plan must run first. The [leader-placement effect](formation_path.md) remains real in these fixtures. Formation state could influence how Arma divides a route around an obstacle.

The unchanged westbound rotation 4 reproduced three short paths and three upright pauses in three subordinates. I then compared west with east in rotations 4 and 2, reversing run order. All 12 entered travel stationary, in `PLANNING / FORMATION PLANNED`, with the slot near [−5, −3] m from the lane start. The restricted leader remained 8 m south. Both arms retained the west cover choice, wall, initial 270° placement, zero prior knowledge, contact, speed release and ordinary dispatch sequence. The diagnostic task reflected only the X displacement at the call, preserving the actual 7.38–7.45 m trip length. Headings and order times varied naturally.

**Isolation.** The [owner check](https://github.com/cedliang/bCombat/blob/7ac415236db82c692bab7a3043800c60abc4d7a3/addons/main/lib/owner.sqf#L288-L298) can reject a MOVE planned more than 2 m from the original task goal. Both diagnostic arms suspended subsequent task polls for six seconds after issue. I counted only consecutive frames with the same task, live movement claim, correct issued point, `MOVE`, matching `LEADER PLANNED` destination, MOVE and PATH enabled and no hop. I ended the comparison at the first conflict or resumption of polling.

| Six subordinates per direction | West, obstructed | East, open |
| --- | --- | --- |
| Dispatch from contact | 0.167–0.268 s | 0.200–0.399 s |
| Confirmed window | 5.99 s each | 2.46–3.36 s |
| First path | Three points to the last setup endpoint in 6/6 | Two points to the east goal in 6/6 |
| Physical travel along X | 3.92–4.65 m west, then stationary in WAIT | 6.41–6.66 m east. No sampled westward excursion from dispatch |
| Closest to old slot | 0.41–1.22 m | 5.83–5.89 m |

The last setup callback ended at [−4.5, −2.5] in 11/12 and at the slot in one west lane. No callback intervened between speed release and return from dispatch. All calls returned `doMove` in their entry frame. Immediately after issue the read was `WAIT / DoNotPlan`. The MOVE event and new destination followed. All east windows ended in `OK` within 1.00 m of the east goal. **The historical upright measure flagged all six east lanes** because the west cover task remained live after MOVE disappeared. Those pauses and later task timeouts cannot diagnose the eastward order.

**Rotation 4, arm 7** (see `orders.svg`). Both calls began facing 334.8°. Times are seconds from contact.

| Event | West | East |
| --- | --- | --- |
| Issue → first path | 0.201 → 0.301, endpoint [−4.5, −2.5] | 0.200 → 0.564, endpoint [+7.51, +0.01] |
| First 0.8 m displacement | 1.199 at [−1.12, +0.01] | 1.096 at [+0.87, +0.59] |
| Later | Stopped at [−3.96, −2.35] at 2.800 through the last isolated frame at 6.223 | Another callback to the same goal at 2.660, OK at 2.693, NO CMD at 2.726. Formation callback at 3.258 |

There was no observed correction from a competing westward trip. Direction and obstacle access changed together. These results cannot identify which engine request produced a particular callback.

## B. Can final hop attempts run out too early?

**Yes for some screened approaches. High confidence in the counter evidence, moderate confidence in later feasibility, no demonstrated gameplay benefit from moving again.** In a separate repeat two soldiers passed a later planning and permission check after exhausting all four attempts. Both already had screening. Two exposed soldiers still failed the obstacle check.

I reconstructed the nine earlier [formation study](formation_path.md) lanes ending at [−7.5, −3.5] from their frame and owner rows. The five final hops slowed 3.668–4.533 s after travel entry. The four timeouts slowed at 4.887–5.567 s. That association alone could not show which checks ran.

The [pinned task](https://github.com/cedliang/bCombat/blob/7ac415236db82c692bab7a3043800c60abc4d7a3/addons/main/lib/task.sqf#L1820-L1955) waits 1.5 s on these ordinary legs and requires distance ≤8 m. Progress resets after 0.4 m displacement. A second without progress qualifies. Recent suppression within two seconds can qualify earlier through low speed, half a second without progress or facing within 35°. Each attempt spends a try **before** planning and sets a 0.5 s cooldown. Speed below 2.2 m/s or half a second without progress permits corners and waives the final 35° test.

### Ordinary execution

Four missions, no extra planner calls. All 12 subordinates became eligible. Across 696 polls, the executor evaluated the inner gate 134 times and tried 46 plans. There were 33 obstacle refusals, six failures to blend into a new stride and four [stance refusals](https://github.com/cedliang/bCombat/blob/7ac415236db82c692bab7a3043800c60abc4d7a3/addons/main/lib/predicates.sqf#L344-L381). All seven straight-only attempts hit obstacles. All three valid plans were accepted, started and completed, including one bend. No attempt lost its task, claim, MOVE or PATH permission. First-leg angles were 44–92° with the slow/stalled exception. No valid plan was lost to the heading guard.

Even after exhaustion, 229 polls still passed the general travel guards, cooldown, 8 m limit and one-second stall threshold. That establishes opportunities to evaluate, without establishing a usable route.

**Lane key.** Original or west-shifted leader, rotation and arm. Slow starts at ≤0.5 m/s after movement, measured from travel entry. Δ is last probe result minus slow start. Negative means the allowance ran out before slowing. O = obstacle, B = no room to blend, S = mission stance, H = successful hop. Screening uses the source-to-torso ray and says nothing about other sightlines. The outcome column shows the first sample at or after hold or timeout/release. The last two columns require screening within 2.2 m of the chosen goal for one second starting by 10 s from contact, or at the final sample respectively.

| Lane | First path points | Slow at (s) | Tries | Δ (s) | Slow interval (s) | Outcome / screened | Sustained | End |
| --- | ---: | ---: | --- | ---: | --- | --- | --- | --- |
| Original 2/6 | 3 | 3.46 | OOOO | +0.83 | 5.22 exposed | Timeout / yes | No | No |
| Original 2/7 | 6 | 4.42 | OBH | +0.23 | 0.26 screened | Hold / yes | Yes | Yes |
| Original 2/8 | 3 | 2.66 | OOOO | +1.23 | 5.32 exposed | Hold / yes | Yes | No |
| Original 4/6 | 3 | 3.19 | OOOO | +0.80 | 4.37 exposed | Hold / yes | No | Yes |
| Original 4/7 | 3 | 2.56 | SOOO | +1.44 | 3.37 exposed | Hold / yes | Yes | Yes |
| Original 4/8 | 3 | 3.12 | OOOO | +0.80 | 6.98 exposed | Timeout / no | No | No |
| West 2/6 | 6 | 5.13 | OOBS | −0.10 | 5.00 screened | Timeout / yes | No | Yes |
| West 2/7 | 6 | 5.80 | OOOO | −1.50 | 4.31 screened | Timeout / yes | No | Yes |
| West 2/8 | 6 | 3.52 | OBSH | +0.83 | 0.87 screened | Hold / yes | Yes | No |
| West 4/6 | 6 | 5.76 | OOOO | −1.33 | 4.29 screened | Timeout / yes | No | Yes |
| West 4/7 | 6 | 3.63 | BSH | +0.83 | 0.86 screened | Hold / yes | Yes | No |
| West 4/8 | 6 | 4.69 | OOBB | −0.23 | 5.23 screened | Timeout / yes | No | No |

- **Exposed.** All five three-point routes ended at [−4.5, −2.5]. All five spent their fourth attempt while already still, with corners allowed. Four later resumed on a goal-ending path and three made it to holding. Original 4/8 remained exposed through release and recorded eleven shots afterwards. Firing shows a response, without establishing its effectiveness.
- **Screened.** All seven six-point routes ended at [−7.5, −3.5]. The four prolonged stops were screened in 189/189 slow samples, still 3.85–4.02 m from goal. All four timed out and released to follow their anchor. All reached screened proximity **after release**, at 12.117–13.927 s. Three retained it at the end. All three successful hops had screening by acceptance and achieved sustained proximity, but only one retained it at the end. No release was logged by the cutoff for the six holds. These are different approaches, not a random comparison of hopping and waiting.

**West 4/8** (see `attempts.svg`). Travel began at 0.331 s. Straight probes at 1.993 and 2.624 hit obstacles. At 4.222 and 4.788 the planner refused the blend. Speed on the fourth try was 1.32 m/s, progress age 0.266 s, suppression age 0.533 s. Screening began at 4.622. The soldier slowed at 5.021, received a goal path at 9.454, moved at 10.249 and timed out at 10.414. The other three screened timeouts stayed slow until release.

### Was another plan possible?

A separate [scheduled observer](probes/cover_path_handover/dry.sqf) ran once after four unsuccessful probes, another live poll, cooldown, ≥1.5 s without 0.4 m progress and speed ≤0.5 m/s. Four of six subordinates qualified. Two took ordinary hops instead. All four checks retained task, order, permissions and position across the probe. None executed the returned plan.

| Repeat | Probe times from contact | Result |
| --- | --- | --- |
| West 2/6 and 2/7 | 7.321, 7.619 s | Both screened. Straight plans of 3.98 and 3.94 m passed the read-only start checks with 3.05 and 2.91 s left. Both tasks timed out. |
| Original 4/7 and 4/8 | 4.696, 5.159 s | Both exposed. Both still returned obstacle with corner planning allowed. One later held, one timed out. |

Each call stayed in one frame and measured about 0–1 ms at timer resolution. Scheduling, extra state reads and animation-cache warming can affect timing. A dry pass cannot establish completion, clearance in motion or protection on arrival. One refusal cannot rule out a later opening.

## Priority for coordinator review

1. **Recognise adequate protection during travel.** Determine whether releasing or holding earlier preserves screening, responsiveness and mission orders. A single observer ray cannot establish adequacy from the soldier's perspective.
2. **Destination accessibility and route selection.** The exposed cases repeatedly failed geometry checks. Reaching the selected point also gave uneven lasting protection.
3. **Final-hop eligibility and attempt consumption.** The missed opportunity is real in two repeats. There is no evidence yet that spending another attempt would help an exposed soldier.
4. **Native formation interaction.** Retain the slot and path telemetry. The mirrored test gives little reason to pursue a general competing-order workaround.

**No gameplay change recommended yet.** The smallest next experiment would pair ordinary travel with an early hold only after a confirmed slow interval, sustained protection against the soldier's perceived threat and unchanged permissions. Use the two west-shifted rotations and an exposed control. Measure time exposed, response, unnecessary repeat orders, retained protection and compliance with a replacement order. Leave the attempt budget unchanged. This experiment awaits coordinator review.

## Verification and handoff

[Reproduction](probes/cover_path_handover/README.md) · [Stable Linux x64 2.22.154089](engine_builds/README.md) · CBA 3.20.0.261124 · bCombat reporting 1.25, full detail, normal direct hops and contact confirmation. Dedicated VR, local subjects, one worker, 11 s stimulus and 14 s observation.

| Input | Revision |
| --- | --- |
| Research base, formation and cover-freeze fixtures | `b695a58bfd303e8a13cd5cdca9d57dc15d9d72a9` |
| Probe and readers | `7dd31c3796047c26fe3cbb294a1465f56fdb66a3` |
| Historical harness and bootstrap | `5354485a49bb023f5f463afc5d61984abb235bfb` |
| Gameplay | `7ac415236db82c692bab7a3043800c60abc4d7a3` |

Valid/attempted missions were 1/1 unchanged, 4/4 directional, 4/4 ordinary snap and 2/2 dry. All 99/99 lanes retained, including 33 focal subordinates. Lanes share a clock. The four ordinary panels produced seven six-point approaches versus nine previously, three hops versus five and the same four screened timeouts. Additional logging can change scheduling. Maximum historical sample gap was 167 ms.

HEMTT check and build with bundled wiki fallback, self-test, 56 historical reader tests, fixture and engine checks and all eleven reconstructed overlay digests passed. No harness-reported script diagnostics. The usual Linux content warning, stock animation and offline startup messages remain. No full suite, benchmark, human playtest or other build comparison.

Local `tmp/cover_path_handover/` contains RPTs and traces under each study, CSVs, both SVGs and previews, pinned clone, checksums and audit logs. The earlier studies remain separate.
