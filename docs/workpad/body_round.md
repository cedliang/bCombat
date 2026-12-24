# 24 December, afternoon: the body, and six branches on today's master

[On the coordinator's desk](README.md) · [The evening round](evening_round.md) came before this · Written by the coordinator, 24 December 2026

## Where things stand

- **Master is `58724f7`.** Since the [integration of the morning](evening_round.md#integrated-on-24-december) it gained the removal of the danger fallback (`cdf7d47`, a merge the maintainer decided), the maintainer's line on driving the body (`30ca605`) and the brief for the study that follows from it (`58724f7`).
- **The next work is the body, not another decision.** The maintainer made it first priority on 24 December. Stage 1, a measurement, is written as [a research brief](../research/body_floor.md) and goes to a Codex session the maintainer starts. Stage 2, building the two largest gaps, waits for it.
- **Six branches hold today's master** and passed the full suite on it, apart from one test that fails by turns. Two more share one conflict and are with a contributor.
- **Answer Close Fire is no longer a playtest candidate by itself.** See [below](#the-maintainers-two-objections-to-the-close-contact-result).

## The maintainer's direction

Three statements of 24 December, in the order they came. They are in the [charter](../../AGENTS.md) and the [roadmap](../decision_roadmap.md#what-the-body-can-deliver); this is how they arose.

### The maintainer's two objections to the close-contact result

The study on `claude/close_contact` found that at 80 m bCombat takes the soldier off a shot he has, and its prototype, Answer Close Fire, recovers three quarters of the loss in three against three ([review](evening_round.md#at-80-m-bcombat-takes-the-soldier-off-his-shot-the-study-and-its-prototype-under-review)). The maintainer objected twice, and both objections hold.

1. **Kills and deaths are one effect there.** The lives saved come from killing three enemies sooner. Against ten, a kill removes a tenth of the fire and the soldier stays as exposed. The branch's own record: three against six ambushers, every squad is wiped out in every arm, and the prototype was not run there. In 24 against 24 it changes nothing. With its range limit removed it costs 3.4 ±1.3 more attackers. *Outnumbered with cover he can fight from was never measured.*
2. **Cover is not one thing.** A soldier could be made more effective in cover, choose cover he can fight from, or move from poor cover to better. These are related, and the study tested them one at a time: the prototype with Fight From Cover gave +0.59 kills, less than the prototype alone.

**What the coordinator concluded, and the maintainer did not dispute.** Every position, the one he stands on included, has protection against the threats he perceives, a shot or none in a given stance, and a cost to reach it. How outnumbered he perceives himself to be sets the weight between protection and shot. Answer Close Fire is the case "here, unprotected, with a shot, at no cost". Immediate Return Fire is the older answer to the same intent: a short fire task at priority 10, decided by a dice roll for every round, refused to a soldier who runs, and interrupted by any cover move at priority 100. Answer Close Fire fires nothing itself; it declines the run and the order to lie down, and leaves the firing to Arma and to return fire. One comparison should replace both.

### Decisions and execution are judged together

The maintainer: the work was driven by tactical decisions, and a benchmark of a decision is only as good as the soldier's ability to carry it out. The evidence was already in the same study: a run to cover at 80 m lasts 2.5 s, 1.14 s of it nearly still, and more than half of the deaths on a run fall in the still parts ([table](../decision_roadmap.md#what-the-body-can-deliver)).

### Driving the body is not cheating

The coordinator had written that turning and posture changes are Arma's animations and cannot be touched. The maintainer corrected that: making a soldier turn at a superhuman rate would be cheating, but carrying out normal behaviour ourselves so that it follows the intent is what direct hops already do. The test now in the charter: could a player's soldier do this, at this speed, knowing only what this soldier knows? "Never aim for him" is the coordinator's addition; the maintainer has read it and not objected.

The [roadmap](../decision_roadmap.md#what-the-body-can-deliver) lists what this reopens. The first two, leaving the idle animation at once and getting up from prone into the run, are the largest measured losses and change no decision.

## The study of the body's floor

**Stage 1, measurement.** [Brief](../research/body_floor.md). For eight kinds of action: what the animation itself takes, what Arma's soldier takes, what bCombat's takes. The maintainer runs it on Codex, whose usage has no five-hour limit, so that the coordinator's usage stays free for coordination. The session leads its own subagents: one per part in its own worktree on `codex/body_floor_<letter>`, a fresh subagent that replays every figure of a part before it counts, a status table in the report's resume note, and the result merged on `codex/body_floor`. The prompt the maintainer was given is in the coordinator's reply of 24 December; its rules are those of the brief plus: at most three subagents on Arma at once, every run through the host's queue, nothing merged.

**Stage 2, building.** One contributor owns the change to the start of a hop, since the first two candidates meet in one file. An independent recount follows. Then the key panels of the six branches are run again on the new base, which is the maintainer's real question: do the branches, and some closed prototypes, look different once the body is quicker?

**Why not otherwise.** Agents that talk to each other help where they own different parts and must agree an interface; here there is one part and one test host. One workflow for both stages would fix in advance what stage 2 must learn from stage 1.

## Six branches on today's master

The maintainer asked for every branch that awaits a playtest or a decision to take master, one Sonnet contributor a branch, and an Opus contributor for a conflict that blocks. Closed prototypes, instruments and archived branches were left alone.

| Branch | Tip | Full suite with a Headless Client on it | What was changed beyond the merge |
| --- | --- | --- | --- |
| `claude/close_contact` | `ba233a5` | 101 of 102 at `c6022be`: `test_answer_fire`. 6 of 6 alone after the move below | Holds the updated `claude/contact_posture`. `test_answer_fire` moved from 200 m beside an attack-test lane to (2950, 3900) |
| `claude/contact_posture` | `d6aa981` | Not run alone; both moved tests passed in the suite above | `test_contact_look` to (4700, 7800), `test_hold_fight` to (400, 6500), out of the attack test's band |
| `claude/handback_keeps_order` | `5c5b767` | 99 of 100: `test_c3_hop_guards`, G9 | Two limits its own fix closed were dropped from the cover-leg plan, which listed them as open and as fixed |
| `claude/leaderless_cover` | `e63e5e0` | 99 of 100: `test_c3_hop_guards`, G8 | Both new lanes of `test_hc_framework_guards` kept. Its lane moved east of the map's edge |
| `claude/wounded_cover_time` | `85541fb` | 100 of 100 | Nothing |
| `claude/first_contact_review` | `44f46e4` | Not run: it changes no code | A benchmark comment that described the removed fallback |

No run had a script error, and `test_hc_locality` passed in each.

- **`test_c3_hop_guards` failed once in two of four suites, at different cases.** Alone, six missions each: 6 of 6 on master `58724f7`, on `claude/leaderless_cover` and on `claude/handback_keeps_order`. The rule written before the run asked for 3 failures of 6 on a branch against at most 1 on master. So it is the test that [fails by turns in a full suite](evening_round.md), not the branches.
- **A test placed beyond the map's edge can fail for the place alone.** The coordinator first moved `test_answer_fire` to (9200, 6800). There the soldier found no cover to run to, and three cases failed. `test_fallback_scope` stands out there and passes, because it needs no cover. *A lane of `test_hc_framework_guards` on `claude/leaderless_cover` is out there too and passed once.*
- **Still against the ground rule.** `test_handback_order` has four lanes 550 to 750 m from attack-test lanes, and `test_leaderless_cover` shares ground with other fighting tests. Neither shares a mission with the attack test under the written plan. Both need a place before a merge.
- **One merge commit names its model.** The contributor on `claude/wounded_cover_time` signed with a model name against its brief. It is pushed; changing it needs a forced push, which nobody has asked for.
- **The branches are two documentation commits and one merge behind master again.** None of it conflicts with them.

**The two that are blocked.** `claude/route_planner_agent` and `claude/combat_handback_playtest`, which contains it, conflict with master in the route planner itself: the branch plans on a hidden agent of its own class, master kept `calculatePath` and changed how long a planner lives and how a request stays open. [The route-answers plan](../plans/route_answers.md) records how the two were meant to combine. An Opus contributor is resolving both, with the suite. *Not back yet.*

## The danger fallback is gone: review and merge

`claude/fallback_removal` at `f5100bd`, merged in `cdf7d47` on the maintainer's word.

- **What it removes.** The stop of 4 to 8 s to fire and the freeze signal that bCombat's danger FSM still gave soldiers in scope and in detail range whom it does not run, with the three FSM states and the two functions that served them.
- **Who that was.** Measured by the contributor on `ea2cb9d`, 24 men of a kind, 35 s with an enemy in view: captives held 22 of 24, fleeing soldiers 0 held and 8 gestures, uninitialised 19. Two kinds the coordinator's question to the maintainer had not named: infantry in a civilian-side group that a mission made hostile, held 24 of 24, and soldiers riding in a truck or open car, never held, 21 gestures among 48. The maintainer was told of both before deciding.
- **Zeus.** Arma made no call to the danger FSM for a soldier under `remoteControl` in four turns of 15 s, against 23 to 30 when he was not controlled. A Headless Client gave the commands; no human curator took part. *A human Zeus taking and releasing a soldier in contact is the open check.*
- **The coordinator's reading of the code.** The FSM that remains hands bCombat's own soldiers to the queue handler and empties the queue for everyone else. Nothing else refers to what was removed. The `forceSpeed 20` of a hop stays, with a comment that no longer names the stop.
- **The coordinator's replay.** `test_fallback_scope` and `test_danger_queue` 6 of 6 each, every logged case with nobody held and nobody signalling. Full suite with a Headless Client 99 of 99, no script errors. The contributor reported the same, and 2 of 2 failures of the rewritten test on master.
- **Not measured.** No benchmark has such soldiers, so there is no comparison of fights. The merged tree itself was built and self-tested, not run through the suite again: it differs from the tested one by documents only.

## What waits for the maintainer

- **Start the Codex session** for the [body's floor](../research/body_floor.md).
- **A playtest of master:** as Zeus, take over and release a soldier in contact; watch an armed captive and a hostile civilian-side fighter meet an enemy. They should keep moving.
- **The playtests of the [morning's list](evening_round.md#playtests)** stand, except that Answer Close Fire is no longer first. The maintainer expects the body work to put the six branches in a new light, so none of them is urgent before it.
- **Choices still open** are [those of the morning](evening_round.md#choices-still-open).
