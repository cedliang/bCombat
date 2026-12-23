# A soldier's normal skill after suppression

[Roadmap](../decision_roadmap.md#what-to-do-next) · Awaiting integration and playtest, 23 December 2026 · Base `67a037c` (v1.29) · Work `claude/skill_baseline_fix`

## Decision and scope

Suppression lowers a soldier's aiming accuracy and spotting distance, and recovery gives them back. On v1.29 a soldier can keep part of the penalty for the rest of the mission. bCombat reads one of its own lowered values, takes it for a change made by the mission, and stores it as the soldier's normal skill.

This change stops that. The size of the penalty, its timing and everything else suppression does stay as they are. There is no new setting.

## Evidence before implementation

### What the engine does

- **Confirmed: `setSkill` applies twice.** It applies at once, and the engine applies the same value again two frames later. After writes in frames 0 and 1, a read in frame 2 returns the value of frame 0 for that one frame. This held in 120 of 120 reads on the server and 120 of 120 on a Headless Client, for `aimingAccuracy` and `spotDistance`, from scheduled and unscheduled code. After single writes at least six frames apart, 180 of 180 reads per cell gave the new value.
- **Confirmed: a client gets its own write back through the server.** It arrives later and is rounded to a step of 1/254, so it can be off by up to 0.002. That rounding stays until the next write.

| Machines | Median delay on the client | Longest of 120 |
| --- | ---: | ---: |
| Both fast | 0.040 s | 0.042 s |
| Server at 10 fps | 0.082 s | 0.142 s |
| Server at 4 fps | 0.203 s | 0.262 s |
| Client at 10 fps | 0.201 s | 0.204 s |
| Both at 10 fps | 0.201 s | 0.203 s |
| Server at about 2 fps | 0.243 s | 0.381 s |

The client and the server ran on one machine, so a real connection adds its own delay to these.

### What that does to v1.29

`bcombat_fnc_suppression_apply_skills` compared the current skill with its last write and took a difference above 0.001 for a change by the mission.

- **On the server**, three calls in neighbouring frames are enough. The third call reads the first call's value. In an instrumented 24 against 24 fight, 6, 5, 1 and 3 soldiers' normal skills moved in four missions of 150 s. Of the 15 calls responsible, 12 came from event handlers and 3 from the maintenance tick.
- **On a client**, the rounding alone is enough. Twelve of 12 soldiers suppressed once on a Headless Client lost normal skill for good: from 0.5 to 0.42, 0.33, 0.29 and 0.12, and eight to 0.098. None of 12 did on the server. The loss is published in `bcombat_skill_orig`, so it stays with the soldier when he changes owner.

The first report blamed a scheduled caller cut in half by the scheduler. That was not the cause. No call was cut in those four missions, and most of the calls responsible cannot be cut. In the twelve later missions on v1.29, 5 calls were cut, and 2 of the 62 losses came from a scheduled caller.

## Change

`apply_skills` keeps the values it wrote to a soldier in the last two seconds, at most 32 of them. A current value that matches one of them is bCombat's own coming back. Any other value is a change by the mission, Zeus or another mod, and becomes the new normal as before. The match allows 0.0002 on the server, which returns the exact value, and 0.0021 on a client. Each sub-skill is compared by itself.

Two seconds is five times the longest delay measured. The newest write never expires, because the last value stays rounded on a client however long ago it was written.

The function now also runs in one piece when a scheduled script calls it.

Under heavy fire the list grows to 20 entries, the longest seen in twelve instrumented fights. That is ten writes a second. The cap of 32 could drop a write still on its way only above 80 a second at the longest delay measured, so repeated equal writes are not merged.

### Candidates

| Candidate | What it gets wrong |
| --- | --- |
| Stop calling it from scheduled code | Most losses start in event handlers |
| Ignore any difference for a frame or two after an own write | Drops a mission's change in that window. Does nothing about the rounding on a client, which stays, or an echo that comes later |
| Compare with the last two writes | Several writes can be on their way to a client at once |
| Raise the tolerance | The server returns an older value, which can differ by any amount |
| Skip a write that repeats the current value | Fewer echoes, same fault |
| **Remember recent own writes and compare by value** | See the limits below |

### When a soldier changes owner

The new owner starts with an empty list and writes the published normal skill. A last lowered write by the old owner that arrived after that would match nothing and become the normal skill.

**It was not seen.** Twelve soldiers changed hands three times each way under four conditions: both machines fast, the server at 10 fps, the client at 10 fps, and both. The old owner wrote a lowered skill on every frame until he lost them. In 288 handovers the new owner never read a lowered value after his own first write, over five seconds of frames. In 216 more the new owner wrote nothing. The value he read in his first frame did not change afterwards. The engine logs "is local - update is ignored" around these handovers, which fits: a machine drops updates for a soldier it owns. That reading of the message is an inference, and all of this ran without network delay.

The change therefore adds no rule for it. Refusing every change for two seconds after a handover would lose the skill of a mission script that sets it when it moves soldiers to a client. The handover test keeps the old owner writing up to the last frame in both directions, so a build or engine that behaves otherwise will fail it.

### Ownership

`bcombat_skill_applied` was one pair of values and is now a list of `[aimingAccuracy, spotDistance, time]`. It stays local to the owner and is still cleared when a soldier becomes local. `bcombat_skill_ac`, `bcombat_skill_sd` and the published `bcombat_skill_orig` keep their meaning. The issuer of the command does not change. The [command inventory](../command_ownership.md) describes the new rule in the same row.

### Limits

- **A mission's change can be mistaken for bCombat's own.** It happens when the new value falls within the tolerance of a write from the last two seconds. bCombat then writes over it, and the mission's change is lost. The soldier keeps the normal skill he had. For one value drawn at random from the range suppression uses, an estimate from the tolerance is 0.1 % per remembered write on the server and 1 % on a client. Only a value below the soldier's normal skill can collide.
- **A mission's write between two bCombat writes in neighbouring frames can be lost.** The second bCombat call reads the echo of the first and writes over the mission's value. v1.29 has the same gap.
- **A script that calculates from the lowered skill** still sets a lowered normal. The ACE flashbang does this: it divides nine skills by 50 and multiplies them back up to seven seconds later. If suppression changes in between, the result is a new normal. The values are ACE's own, so nothing in this change can recognise them. A remedy would leave skills alone while `ace_grenades_flashStrength` is above zero and forget the remembered writes afterwards. On a client the rounding of the divided value comes back multiplied by 50, up to 0.1.
- **A soldier who already lost skill in a running mission is not repaired.** The loss overwrote the stored original. A new mission starts clean.

## Verification

| Check | What it shows |
| --- | --- |
| `test_skill_baseline` | On the server: bCombat's own penalty never becomes the normal, through writes in neighbouring frames, a scheduled caller, a long burst and a Zeus takeover. A mission that lowers or raises skill before or during suppression is respected and keeps its value |
| `test_hc_skill_baseline` | The same on a Headless Client, then a handover of six suppressed soldiers to the client and back while the old owner still writes, with a mission change on two of them |
| `test_suppression_fsm`, `test_t9_suppression`, `test_mission_compat` | What was already covered |

### Criteria for the fights

Written before any fight on the fixed build. Everything runs with the benchmark mission's own settings, which hold a rifleman's suppressive burst to 0.2 s where the mod ships 1.5 s.

**1. Does the fault stop?** The instrumented 24 against 24 fight counts every call that moves a normal skill. The mission changes no skill, so every one is a loss. Base against fix, five mirrored pairs at 0.2 s and five at 1.5 s. The fix passes with no loss in any mission. One loss is a failure and gets investigated.

**2. Does the fix change how fights play with every soldier on the server?** The standard panel, `67a037c` against the fix, ten mirrored pairs at 30 fps and ten at 60 fps, read with `paired_floor.py` against the same-build controls `ab1-c8d34a056de8` and `ab1-c0f857f2c312`. A handful of 48 soldiers losing some skill during 150 s should be too small to see here, so the expected result is no difference.

- A difference counts only at three standard errors or more with at least nine of ten pairs the same way, or when both frame rates show it at two standard errors in the same direction and their controls do not.
- The measures are attackers alive, defenders alive, hits and rounds, time standing blind and the standing share. A difference in the standing share below 0.05 is no evidence. The controls differ by up to 0.047 between two copies of one build.
- Ten pairs find a change in attackers or defenders alive of about 0.2 of a side, which is five soldiers. A smaller cost stays unseen, and "no difference" will mean no more than that.

**3. What does the fault cost when a side belongs to a client?** The same scene with the three attacking squads handed to a Headless Client before the fight, ten missions of each build, half of them mirrored. First the share of living attackers whose normal skill is lowered at the end, which has to be zero on the fix. Then attackers and defenders alive, at three standard errors between the builds. One orientation pointing the other way is enough to withhold the claim.

**What would change the decision.** A loss on the fix, or a counted difference against it in attackers or defenders alive, stops the delivery until it is explained. No difference in the panels does not: the fault is proved by the tests and the count.

## Results and handoff

### The fault stops

Six mirrored pairs at each burst length, both sides on the server, 30 fps, 150 s.

| Suppressive burst | Run | v1.29: losses, soldiers | Fix: losses |
| --- | --- | --- | --- |
| 0.2 s, the benchmark's | `ab1-6e7dc14f3292` | 29 losses, 26 soldiers in 6 fights (2 to 8 a fight) | 0 in 6 fights |
| 1.5 s, as shipped | `ab1-178654e589f2` | 33 losses, 27 soldiers in 6 fights (2 to 6 a fight) | 0 in 6 fights |

Each fight has 48 soldiers. Burst length made no difference to the count. The v1.29 losses came from rounds and hits (47), the maintenance tick (13) and cover arrival (2).

### With everybody on the server, nothing to see

`67a037c` against `6660bef`, ten mirrored pairs at each frame rate, mission digest `94e4cef1e9b8`, all missions healthy at full speed.

| Measure | 30 fps `ab1-65161836cf0d` | 60 fps `ab1-9f17b6616eee` |
| --- | --- | --- |
| Attackers alive | 0.77 to 0.80, +0.6 SE | 0.86 to 0.83, −0.6 SE |
| Defenders alive | 0.18 to 0.14, −0.8 SE | 0.14 to 0.15, +0.3 SE |
| Hits by attackers, per fight | 62 to 66, +1.4 SE | 69 to 66, −0.5 SE |
| Hits by defenders, per fight | 21 to 19, −0.5 SE | 15 to 16, +0.2 SE |
| Bursts by attackers, per fight | 532 to 516, −0.8 SE | 564 to 524, −1.4 SE |
| Bursts by defenders, per fight | 224 to 189, −1.5 SE | 209 to 202, −0.3 SE |
| Time standing blind | 0.14 to 0.16 | 0.15 to 0.16 |
| Standing share after 20 s | 0.485 to 0.458, −1.6 SE | 0.475 to 0.462, −0.9 SE |

The log holds at most one burst per soldier every 1.2 s, so bursts are counted and not single rounds.

One row of `paired_floor.py` met the mark at 30 fps: followers stood less after 90 s, 0.459 to 0.408, −3.0 SE, nine of ten pairs. At 60 fps it was −0.022, −1.1 SE and five of ten. Leaders went the other way at 30 fps, +0.080 at +2.0 SE. One row out of 21, at one frame rate, only just over the line, is not claimed as an effect. No outcome moved.

### With the attackers on a client, the fault is everywhere and the outcome still does not move

Ten fights of each build, west and east in turn within a mission, 0.2 s bursts, client at 47 to 50 fps.

| After 150 s | v1.29 | Fix |
| --- | --- | --- |
| Living attackers with a lowered normal skill | 194 of 198 | 0 of 200 |
| Their mean normal aim, 0.5 at the start | 0.22 | 0.50 |
| Attackers alive, of 24 | 19.8 | 20.0 (difference 0.2, SE 1.5) |
| Defenders alive, of 24 | 4.7 | 4.0 (difference −0.7, SE 1.5) |
| Hits on defenders per 100 rounds by attackers | 9.1 | 9.0 (difference −0.1, SE 1.3) |

After 30 s it was already 197 of 223.

**What this can show.** Ten fights a side would show about 4.5 men more or fewer alive, or a hit rate changed by about two fifths. Anything smaller stays hidden. In this scene, losing more than half of the normal aim cost less than that. The fights last 150 s and the loss lasts the mission, so this says nothing about a second or third fight. How much `aimingAccuracy` alone changes hits at a given range was not measured.

### Tests

Alone, twenty repeats each, no script errors on either build.

| Test | v1.29's addons | Fix |
| --- | --- | --- |
| `test_skill_baseline` | 0 of 20 in each of two runs | 20 of 20 in each of three runs |
| `test_hc_skill_baseline`, with both handovers under fire | 0 of 20 | 20 of 20 |
| `test_suppression_fsm` | 20 of 20 | 20 of 20 |

On v1.29 the same twelve checks of the server test failed in all twenty repeats of the run at 30 fps: the cases N1, N2, N3, N5 and M4. The cases M1 to M3, a mission's own change, pass on v1.29 as they should.

The full suite with the client passed 93 of 93 on `6660bef`, before the handover case was added to `test_hc_skill_baseline`. The addons are the same since.

**Next action** — Review and integration by the coordinator, then a playtest. Open: a handover over a real connection, the ACE flashbang, and how much `aimingAccuracy` alone changes hits at a given range.
