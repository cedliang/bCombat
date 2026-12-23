# The evening round, 23 December 2026

[Workpad index](README.md) · [The successor round](successor_round.md) · [Release 1.29](../plans/release_1_29.md)

After v1.29 the maintainer asked for six pieces of work, each by a contributor in its own worktree and branch from master `67a037c`. He allowed up to six at once. Their rules are in `tmp/ov/briefs/RULES_ROUND3.md` in the main checkout, outside the repository, with one brief each beside it. Every contributor checks the findings its brief rests on before building, and reports that check first.

| Branch | The question | What can end it early | State |
| --- | --- | --- | --- |
| `claude/skill_baseline_fix` | Fix the fault by which a soldier's skill stays lowered after suppression, with a test that fails on master every time, then measure what it cost in fights | Nothing: a fix is wanted | Running |
| `claude/follower_bound` | Does a follower in a quiet hold, or standing near his slot late in a fight, have protected ground ahead that he could choose? If so, build that move behind a setting and measure it | A count that finds nothing to choose | Running |
| `claude/covering_fire_volume` | Review the study of what incoming fire does. Can a soldier fire at a position he remembers while the enemy is out of sight, and can that fire be owned and ended? If so, reopen the covering-fire prototype | The review, or no usable command | Running |
| `claude/test_reliability` | Four tests fail by turns. For each: a real fault, a fixture too tight, or a dependence on load? Fix what can be shown | Nothing | Running |
| `claude/first_contact_review` | Review the study of the first ten seconds of contact. What does a switched-off bCombat run, and why does a soldier at rest fire half as fast as Arma's? Research only | Nothing | Running |
| `claude/framework_guards` | Reproduce the framework study's conflicts with scripted stand-ins and fix the real ones: a stop animation over a surrender, and AI features restored over a framework's own lock | A conflict that does not reproduce | Running |

The last three came out of the coordinator's reading of research branches that nobody had reviewed. Each of those studies names something that may be a fault.

## What the first checks found

Each contributor recounted the numbers its brief rests on. All of them reproduce. What changed is how to read them.

**Covering fire.** The study of the receiving end holds: every cell recomputed from raw shot times matches. Three readings do not survive, one of them the coordinator's own.

- **The response to incoming fire is a switch, not a dial.** At 175 m a soldier under 2 to 20 close passes in ten seconds fires at about a third of normal whatever the number, and only above 20 does it fall further. One pass holds him for about twelve seconds.
- **So the closed prototype did not lack volume**, as the coordinator had inferred. Its enemies were already taking 2.3 to 3.8 passes in ten seconds each, the flat part of the curve, and they did respond: an enemy with under one pass fired 10.0 rounds in ten seconds, with 2 to 4 passes 8.2 and with 4 to 8 passes 6.5 (264 crossings pooled, a correlation). The prototype's record had reported only the noisier passes on the runner.
- **The gain is in the first passes on an enemy nobody is firing at**, which is when the squad has lost sight of him. The existing benchmark, with everyone in view and the enemy already pressed, would not show it.
- **A risk for fire at a remembered position**: an enemy is out of sight because something is in the way. If it stops bullets the rounds strike it, and strikes do nothing. The contributor will measure passes delivered for each kind of screen.
- The study's range of 22% to 44% is really 22% to 55%, and its own rows suggest the suppression level, not posture, is what costs aim.

**The follower's bound.** The brief's numbers reproduce from the raw logs with the contributor's own scripts. Five readings are narrowed.

- **"On a plan of his own toward the waypoint" overstated v1.25.** 0.56 was time on a plan of his own to anywhere. Late followers whose destination is within 3 m of the goal are 0.29 to 0.35 of the time on v1.25 and 0.03 to 0.05 on master. The direction holds.
- **The earlier bound's negative does not cover these men.** It was offered to followers too, but aimed at the formation slot and refused to a man already near it.
- **The panel scene is sparse**: lee to lee is 45 to 50 m, beyond the mod's 40 m search radius.
- **A first estimate from geometry alone**, an upper bound: protected ground at least 4 m ahead and within 40 m exists in about 1% of quiet-hold samples and about 60% of samples near the slot after 90 s (25% within 25 m).
- **Read in code:** on a live MOVE waypoint a hold's own search area is 8 m around the formation slot, and a free soldier gets no offer of a trip at all. So today's comparison never sees ground ahead at either moment. That is a deliberate leash and not a comparison that was lost.
- Next: thresholds in a commit, then a log-only trace with the mod's own solver on the panel scene and a village.

**The unreliable tests.** The study's account of `test_hc_locality` reproduces and its proposed correction looks right: the late walk is the engine's and the fixture counts from the wrong moment. Its account of `test_attack_cover` K2 does not survive.

- **K2 is not a stop lost to a re-issued move.** In 25 archived failures with a decision log, 3 had no re-issue at all and in the other 22 the re-issue came 0.55 to 5.4 s before the stop. The new lead: the stop works but stays buried under the ATTACK, the move's destination is left behind, and the engine resumes it later. To be shown.
- **`test_initiative` points to its fixture**: in 28 of 33 logged failures the soldier was crouched when asked, where the fixture wants a prone pose the engine may raise.
- **`test_cover_launch_waypoints`** fails first in a mission 8 of 16 times with a Headless Client connecting and 0 of 8 without one, and 2 of 24 later in a run. Always the hop is refused and replaced by a walk.

## `claude/harness_speed`

Handed back at `dc89e17` and cleaned to `9bb6e35` at the coordinator's request: the probe scripts carried absolute home paths. Tools and documents only. Under review: see the [successor round](successor_round.md).
