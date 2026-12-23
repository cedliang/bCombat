# A soldier's normal skill after suppression

[Roadmap](../decision_roadmap.md#what-to-do-next) · In progress, 23 December 2026 · Base `67a037c` (v1.29) · Work `claude/skill_baseline_fix`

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

The first report blamed a scheduled caller cut in half by the scheduler. That was not the cause. No call was cut in the four instrumented missions, and most of the calls responsible cannot be cut.

## Change

`apply_skills` keeps the values it wrote to a soldier in the last two seconds, at most 32 of them. A current value that matches one of them is bCombat's own coming back. Any other value is a change by the mission, Zeus or another mod, and becomes the new normal as before. The match allows 0.0002 on the server, which returns the exact value, and 0.0021 on a client. Each sub-skill is compared by itself.

Two seconds is five times the longest delay measured. The newest write never expires, because the last value stays rounded on a client however long ago it was written.

The function now also runs in one piece when a scheduled script calls it.

### Candidates

| Candidate | What it gets wrong |
| --- | --- |
| Stop calling it from scheduled code | Most losses start in event handlers |
| Ignore any difference for a frame or two after an own write | Drops a mission's change in that window. Does nothing about the rounding on a client, which stays, or an echo that comes later |
| Compare with the last two writes | Several writes can be on their way to a client at once |
| Raise the tolerance | The server returns an older value, which can differ by any amount |
| Skip a write that repeats the current value | Fewer echoes, same fault |
| **Remember recent own writes and compare by value** | See the limits below |

### Ownership

`bcombat_skill_applied` was one pair of values and is now a list of `[aimingAccuracy, spotDistance, time]`. It stays local to the owner and is still cleared when a soldier becomes local. `bcombat_skill_ac`, `bcombat_skill_sd` and the published `bcombat_skill_orig` keep their meaning. The [command inventory](../command_ownership.md) has the entry.

### Limits

- **A mission's change can be mistaken for bCombat's own.** It happens when the new value falls within the tolerance of a write from the last two seconds. bCombat then writes over it, and the mission's change is lost. The soldier keeps the normal skill he had. For one value drawn at random from the range suppression uses, an estimate from the tolerance is 0.1 % per remembered write on the server and 1 % on a client. Only a value below the soldier's normal skill can collide.
- **A mission's write between two bCombat writes in neighbouring frames can be lost.** The second bCombat call reads the echo of the first and writes over the mission's value. v1.29 has the same gap.
- **A script that calculates from the lowered skill** still sets a lowered normal. The ACE flashbang does this: it divides nine skills by 50 and multiplies them back up to seven seconds later. If suppression changes in between, the result is a new normal. The values are ACE's own, so nothing in this change can recognise them. A remedy would leave skills alone while `ace_grenades_flashStrength` is above zero and forget the remembered writes afterwards. On a client the rounding of the divided value comes back multiplied by 50, up to 0.1.
- **A soldier who already lost skill in a running mission is not repaired.** The loss overwrote the stored original. A new mission starts clean.

## Verification

| Check | What it shows |
| --- | --- |
| `test_skill_baseline` | On the server: bCombat's own penalty never becomes the normal, through writes in neighbouring frames, a scheduled caller, a long burst and a Zeus takeover. A mission that lowers or raises skill before or during suppression is respected and keeps its value |
| `test_hc_skill_baseline` | The same on a Headless Client, then a handover of six suppressed soldiers to the client and back, with a mission change on two of them |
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

**Next action** — The fights above, then the repeated tests and the full suite.
