# Close contact: why bCombat loses men and kills at 80 m

[Research queue](README.md) · 24 December 2026 · Branch `claude/close_contact` from `883316b`, whose `addons/` is `master` at `710a18a` plus two experimental settings, both off · Answered. The prototype (`docs/plans/answer_close_fire.md` on `claude/close_contact`) is measured and off by default

**On master as evidence and tools only, since 24 December 2026.** The probe and its readers are in [`probes/first_contact/arms`](probes/first_contact/arms/run.py) and run against any build. The prototype stays on its branch: the maintainer objected that the result of one small fight (six soldiers against three ambushers, which the coordinator had described to him as three against three) does not carry to uneven fights and that cover is several related things, and made [what the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) the first priority ([record](../workpad/body_round.md#the-maintainers-two-objections-to-the-close-contact-result)). Arms that switch on a setting master does not have (`look`, `fight`, `answer`) change nothing there.

## Question

At 80 m behind low walls, a bCombat squad caught walking by three ambushers kills fewer of them than the same squad under Arma's own danger handling, and loses more men (first measured (`docs/plans/contact_posture.md` on `claude/close_contact`)). Which of the things bCombat does to a soldier in the first minute costs the lives and the kills, and what would he have to do instead?

## Answer

**In the first ten seconds bCombat takes the soldier off a shot he already has.** It does so with two orders, the run to a barrier a few metres away and the order to lie flat. Either alone costs him little, because the other then takes its place. Without both, a squad at 80 m fights as well as under Arma's own handling: 0.9 more kills of three and 0.26 more of each soldier's life.

What he should do instead is weigh the shot in hand against leaving it. That is one more option in the decision he already makes. The prototype (`docs/plans/answer_close_fire.md` on `claude/close_contact`) does this and brings back most of the gap.

## What the first logs already say

Read from the 32 missions of the contact-posture work (`E60`, `E30`, build `04672d8`), before any new run.

- **Those missions fought three waves on ground 60 m apart, and shipped bCombat did worst on fresh ground.** In first waves only, Arma's handling kills 1.28 ±0.19 more of the three and loses 0.40 ±0.06 fewer a soldier. In all waves together it was 0.80 and 0.25. *Why the ground matters is not known.* The study of plain-Arma arms on `claude/true_arma_arms` found the same trap. Every new panel here fights one wave a mission.
- **It is a race for the first ten seconds.** In seconds 2 to 5 Arma's squads fire 3.9 rounds a soldier against 1.4. By second 10 they have killed 2.0 of the three against 1.1. In the first 5 s the deaths hardly differ (0.04 ±0.03). Five sixths of the extra dead fall later, to ambushers who should have been dead.
- **Half the shipped dead died on a cover run** (51% of 629), and more than half of those while standing still or under 1 m/s in it. The barrier is 6 m away. A run lasts 2.7 s in the median, with little movement in its first 1 to 2 s and 0.1 rounds fired. 30% of the runs that begin in the first second end in death.
- **Without Reactive Cover they lie down instead,** at 0.6 s in the median. Lying in the open at 80 m they are hit as often as Arma's kneeling men (0.27 against 0.23 times a second) and fire more slowly (1.3 against 2.2 rounds a second).
- **In the same posture with a view, shipped soldiers fire nearly as fast as Arma's** (1.8 against 2.2 rounds a second on one knee).

## Results

448 one-wave missions, 320 at 80 m and 128 at 200 m, half at 30 and half at 60 fps, build `883316b`, 60 s from the ambushers' first round. No mission fell under its frame floor and no script error appeared. ± is one standard error over missions. The logs lie under `.claude/worktrees/agent-aa9a55ef847646ee3/.hemttout/test/close_contact/`, folder names in brackets. Kills are of three ambushers.

### The gap at 80 m stands

Arma's handling kills **1.02 ±0.07** more than shipped bCombat (2.80 against 1.78) and loses **0.27 ±0.02** fewer men a soldier (0.33 against 0.60) [`P1a`–`P1d`, `P2a`–`P2d`, `P4a`, `P4b`]. The two shipped squads of a mission differ by −0.08 ±0.12 kills and 0.02 ±0.03 deaths, so the control holds. Two of 2,642 squads with survivors turned back by more than 15 m.

| Seconds | 0–2 | 2–5 | 5–10 | 10–15 | 15–60 |
| --- | --- | --- | --- | --- | --- |
| Rounds a soldier, shipped | 0.3 | 1.1 | 2.6 | 1.8 | 3.0 |
| Arma's | +0.2 | **+2.3** | +1.7 | −0.7 | −1.8 |
| Kills, shipped | 0.0 | 0.3 | 0.5 | 0.4 | 0.6 |
| Arma's | 0.0 | +0.1 | **+1.1** | 0.0 | −0.3 |
| Deaths a soldier, shipped | 0.08 | 0.18 | 0.17 | 0.06 | 0.12 |
| Arma's | 0.00 | −0.01 | **−0.11** | −0.04 | −0.10 |

The rounds come first, the kills follow, and the lives follow the kills. The median soldier of Arma's fires after 2.8 s, ours after 6.7 s. By second 5, 82% of theirs have fired and 40% of ours. Their squad has killed all three after 9.7 s in the median.

### The table of arms

Each arm switches one thing off. Bold marks a cause by the rule above: 0.32 kills or 0.10 deaths at three standard errors.

| 80 m | Missions | Kills | Deaths a soldier | First round, median s |
| --- | --- | --- | --- | --- |
| Shipped | 320 | 1.78 | 0.60 | 6.7 |
| No Reactive Cover | 128 | +0.41 ±0.14 | **−0.12 ±0.04** | 3.3 |
| No run to cover, still ducks | 128 | **+0.45 ±0.15** | −0.06 ±0.04 | 3.4 |
| Run without a hold | 128 | +0.34 ±0.14 | −0.07 ±0.03 | 7.2 |
| No direct hop | 128 | −0.18 ±0.16 | +0.07 ±0.04 | 7.7 |
| No stance orders | 128 | −0.22 ±0.15 | −0.01 ±0.04 | 4.8 |
| No suppression level | 128 | +0.20 ±0.15 | −0.04 ±0.04 | 4.7 |
| No aim or spotting penalty | 128 | +0.08 ±0.16 | +0.01 ±0.04 | 6.8 |
| No fire task, no bursts | 128 | −0.35 ±0.14 | +0.06 ±0.03 | 8.2 |
| No voluntary action, Halt Cover or alertness | 128 | +0.26 ±0.15 | −0.04 ±0.04 | 6.7 |
| **Neither run nor stance orders** | 64 | **+0.86 ±0.15** | **−0.26 ±0.05** | 2.4 |
| **Neither run nor suppression level** | 64 | **+0.89 ±0.13** | **−0.24 ±0.04** | 2.4 |
| **Neither Reactive Cover nor stance orders** | 192 | **+0.86 ±0.09** | **−0.26 ±0.03** | 2.3 |
| Run without a hold, no stance orders | 64 | −0.12 ±0.23 | −0.05 ±0.05 | 4.5 |
| Everything off | 192 | +1.09 ±0.09 | −0.27 ±0.02 | 2.7 |
| Arma's handling | 320 | +1.02 ±0.07 | −0.27 ±0.02 | 2.8 |

- **Everything off equals Arma's handling** (+0.02 ±0.08 kills, 0.00 ±0.02 deaths). At 80 m nothing else acts.
- **Two orders make the whole difference, and only together.** The run to cover and the order to lie down. Neither alone gives back half. Without both, all of the lives and 0.84 of the kills are back. The suppression level counts only through the stance: it opens the window in which he is told to lie down.
- **Why they need each other.** Without the run he is told to go flat, and spends 3.4 of the first 10 s prone in the open. Without the stance orders he runs as before.
- **The fire task helps.** Without it a squad kills 0.35 ±0.14 fewer, and a second run gave 0.32 ±0.16 [`P7a`, `P7b`]. Together that is 0.34 ±0.11, a cause by the rule, in bCombat's favour. With `doTarget` in place of `doFire`, the form of `claude/fire_order_release`, it does as well (−0.10 ±0.15 kills, +0.04 ±0.04 deaths against shipped).
- **The hold and the voluntary actions** cost at most a little.
- **The prototype's panels repeat the main arms** [`P5a`, `P5b`, `P7a`, `P7b`]. Neither run nor stance orders: +0.93 ±0.10 kills and −0.27 ±0.03 deaths on 128 further missions. Arma's handling: +0.76 ±0.09 and −0.22 ±0.02 on 224.

### The mechanism: he is taken off his shot

What a second is worth to a soldier in the first ten, all shipped squads:

| State | Seconds | Rounds a second | Hits taken a second |
| --- | --- | --- | --- |
| On a run to cover | 2.7 | **0.02** | **0.30** |
| One knee, sees and knows the enemy | 1.4 | 1.66 | 0.13 |
| Prone, sees and knows him | 0.9 | 1.07 | 0.24 |
| Prone, cannot see him | 0.8 | 0.19 | 0.03 |

*The hit rates are not a clean comparison of postures, because a soldier kneels longer once the enemy is dying.* The rounds are. Arma's soldier spends 2.5 s on his knee with the enemy in view and 0.9 s prone.

**Was the decision to run sound at 6 m and 80 m? No.** A run costs 2.5 s and 0.75 hits and brings 0.05 rounds. The same time on one knee brings four rounds for 0.33 hits. A quarter of the 4,481 runs ended in death, and 48% of the 2,314 shipped dead died on one. The place it leads to does protect him: 0.03 hits a second there. But he sees nothing from it, and by then the fight is lost.

**He leaves before he knows, and he leaves when he is ready.** In the first two seconds, 71% of the runs begin before he has found the shooter, and those are the deadliest (30%). He would have found him: 96% have, two seconds after their first close round. Of the 1,223 runs that begin between seconds 2 and 10, nearly all are of soldiers who see and know the enemy. Two thirds of these had fired in the three seconds before, with the weapon on the target (2° off in the median).

**Not the explanation:**

- *The rounds after a change of posture* ([firing range](skill_hit_curve.md)). Arma's soldiers change posture as often (7.1 times a soldier against 6.4) and fire as many rounds within two seconds of a change (44% against 38%).
- *The aim and spotting penalty.* Suppression is 14 in the median between seconds 3 and 5. Without the penalty nothing changes.
- *A hit changes his chances, not the answer.* Of those hit in the first ten seconds, 63% are dead ten seconds later in the shipped squads, 68% where nobody runs and 54% in Arma's.

### The still second of a run

A run lasts 2.50 s in the mean, 1.14 s of it under 1 m/s. Where that goes, over 4,481 runs of shipped squads [`P1`, `P2`, `P4`]:

| What he is doing | Seconds a run | Share of the deaths on a run (1,083 traced) |
| --- | --- | --- |
| Moving | 1.38 | 46% |
| Walk ordered with `doMove`, body not yet moving. A third of this is turning | 0.45 | 25% |
| Changing posture, mostly getting up from prone | 0.37 | 22% |
| Direct hop running, turning or starting | 0.27 | 5% |
| Waiting for the walk to be issued | 0.02 | 0.3% |

**How the walk was issued first:** `doMove` because there was no room to blend into a hop, 1,748 (22% dead). Direct hop, 1,558 (21%). `doMove` for a wounded man, 495 (**53%**). `doMove` because his leader was moving to cover too, 304 (13%). Obstacle in the way, 159 (31%). Other, 217.

**The faults that other work suspects here**

| Suspect | Count | Reading |
| --- | --- | --- |
| A route answer lost or late (`claude/sweep_and_routes`) | 102 of 4,460 runs waited more than 0.25 s for their first order, 20 more than 0.5 s | Not here. The median wait is 0.03 s |
| A run called off under Arma's attack order (`claude/test_reliability`) | 123 runs began under an ATTACK, 44 of them dead. Two were called off for it | Not here |
| The turn before a direct hop, slower at low frame rates | 0.25 s a run at 30 fps, 0.29 s at 60 | Real, 5% of the deaths on a run, and no slower at 30 fps |
| A squad whose leader is dead (`claude/sweep_and_routes`) | Counted in `P5`, whose samples carry the leader's state, 128 missions. 260 of 1,821 runs were asked for while the leader was dead. 35 men died on them, **7%** of the 468 deaths on a run. At the moment of death the leader was dead for 69 of the 468, 15% | A small part here. Such a run ends in death less often (13% against 20%), but it is called off as *order replaced* twice as often: 44% against 22% |
| The leader himself | 707 runs, **54%** dead, 34% of the deaths on a run | He walks in front, and gets the fire |
| The ten-second limit for a wounded man (`claude/wounded_cover_time`) | 65 walks of the wounded timed out. 20 soldiers were dead within 10 s of a timeout, of 2,314 dead | It could touch 1% of the deaths at 80 m |

**A soldier called off in mid-run often dies.** 1,038 of the 4,481 runs end that way, and 45% of those soldiers are dead within ten seconds, against 23% of those who reach a hold. *Whether the new order or the open ground kills him was not examined.*

So the still second is mostly the body: starting to walk, turning and getting up. No single fault in the code holds him there. Removing it would shorten a run that should not have started.

### At 200 m the same orders cost kills, not lives

128 missions [`P3a`, `P3b`]:

| 200 m | Kills | Deaths a soldier |
| --- | --- | --- |
| Shipped | 2.13 | 0.22 |
| Fight From Cover (two squads) | +0.28 ±0.10 | −0.06 ±0.02 |
| No Reactive Cover | +0.57 ±0.10 | −0.02 ±0.03 |
| No stance orders | −0.04 ±0.14 | 0.00 ±0.03 |
| Neither | +0.68 ±0.10 | −0.03 ±0.02 |
| Everything off | +0.71 ±0.08 | 0.00 ±0.03 |
| Arma's handling | +0.44 ±0.12 | +0.07 ±0.03 |

- **A finding by the plan's rule: everything off does not equal Arma's handling here.** It kills 0.27 ±0.09 more and loses 0.07 ±0.03 fewer. The difference lies inside the margins set beforehand but beyond two standard errors. What the cut leaves in place is bCombat's own danger FSM in Arma's stead, hearing, and the skill bookkeeping. *Which of them helps was not examined.*
- **Shooting back at once pays here too, but not in every fight.** The prototype without its limit of range gains 0.72 ±0.10 kills at 200 m and 0.84 ±0.15 at 300 m. Against an enemy who cannot be beaten it gives up more than half of the lives that bCombat saves there, and in 24 against 24 it costs the attackers 3.4 ±1.3 men of 24. The figures (`docs/plans/answer_close_fire.md` on `claude/close_contact`). So at 200 m the run to cover has a price and a use. At 80 m it has only the price.
- **Fight From Cover** gains less than its mark of 0.36 kills, and saves lives. See its record (`docs/plans/contact_posture.md` on `claude/close_contact`).

### Does it hold elsewhere at close range?

32 missions a scene, half at 30 and half at 60 fps, all at 80 m [`X1` to `X4`]. *Neither* means no run and no stance orders. The rule set beforehand: the cause holds in a scene if *neither* gains 0.32 kills (0.64 against six) or saves 0.10 deaths, beyond two standard errors.

| Scene | Shipped, kills / deaths | Neither | Arma's handling | The cause |
| --- | --- | --- | --- | --- |
| No cover at all | 2.09 / 0.58 | +0.47 ±0.27 / −0.14 ±0.07 | +0.28 ±0.30 / −0.07 ±0.08 | **Not shown** by the letter, 1.8 standard errors. Nobody runs here, and without the stance orders alone: +0.50 ±0.21 / −0.17 ±0.06 |
| Walls that hide a standing man | **0.66** / 0.65 | **+2.16 ±0.19 / −0.29 ±0.07** | +2.13 ±0.17 / −0.32 ±0.06 | **Holds, and is far larger.** From behind such a wall he sees nothing: 15 s blind of the minute |
| Ambushers who advance | 2.81 / 0.28 | +0.19 ±0.08 / **−0.12 ±0.05** | +0.19 ±0.08 / −0.06 ±0.04 | **Holds,** in lives. Everybody wins this fight |
| Six ambushers | 0.05 of 6 / 1.00 | +0.45 ±0.21 / −0.02 ±0.02 | +0.11 ±0.09 / 0.00 | **Not shown.** Every squad is wiped out, under Arma's handling too |

### At 80 m the fields are not equal, and what that did to first waves

The nine fields of a mission stand in three columns, 2.9 km apart. In the 2,880 squads at 80 m, with each arm's mean taken out:

| Fields | Kills | Deaths a soldier | Hits on the enemy a round, all arms |
| --- | --- | --- | --- |
| 0, 3 and 6 | +0.08 ±0.04 | −0.02 ±0.01 | 0.24 |
| **1, 4 and 7** | **−0.32 ±0.04** | **+0.08 ±0.01** | **0.18** |
| 2, 5 and 8 | +0.24 ±0.04 | −0.06 ±0.01 | 0.28 |

The three fields of a column agree, and in the middle column Arma's men too need more rounds for a kill. So it goes with the place on the map and not with a decision. *Why is not known.* At 200 m there is no such difference (none beyond 0.05 kills). Here every arm visits every field equally often, so it cancels.

In the three-wave panels of the contact-posture work it cancels only over all waves. **Their first waves put each arm on the same three or six fields in every mission:** Look Before Lying Down always on the middle column, Arma's handling always on the third, shipped never on the third. So their first-wave figures at 80 m mix the arm with its field, mine in the section above and the coordinator's recount alike. The trap of used ground is real as well: on the middle column alone, shipped kills 1.25 in the first wave and 2.50 in the third.

### What was not found

- **What else acts at 200 m,** where everything off beats Arma's handling by 0.27 ±0.09 kills and 0.07 ±0.03 lives. One panel, not repeated.
- **Why the middle fields lose at 80 m.**
- **Why the run goes wrong so often for the leader:** half of his runs kill him. He is in front and is shot at first. *Whether he should run at all when his squad follows him into it was not examined.*
- **Night, machine guns, towns and soldiers on a headless client** were not in any panel.

## Replay

From the repository root, with the [Arma test setup](../../tools/AGENTS.md). One wave a mission, every arm once or twice in nine squads:

```
python3 docs/research/probes/first_contact/arms/run.py mixed:128 --scene cover_80_lethal --mode YELLOW --waves 1 --window 60 --fps 60 \
  --set B,B,N,B-answer,B-answer,B-fight,B-answer+fight,B-run+stance,B-look --out OUT --ref 5afaf68
python3 -I docs/research/probes/first_contact/arms/read_postures.py OUT
```

`arms.sqf` explains the arms, `run.py` lists the scenes. Panels and seeds: 80 m `P1` to `P5`, `P7`. 200 m `P3`, `P6`. 300 m `V2`. Other scenes `X1` to `X4`. An enemy who takes no damage: `U1` at 80 m, `V1` at 200 m. The pilots `S1`, `S2` and `T1` to `T5` are not counted.

## The plan as it was written before the runs

**Scene.** `cover_80_lethal` of the [arms probe](probes/first_contact/arms/arms.sqf): nine squads of six side by side, each walks into three ambushers at 80 m, a low concrete barrier 6 m in front of every soldier. 60 s. YELLOW. **One wave a mission**, half the missions at 30 fps and half at 60. Shipped burst lengths. Build `883316b`.

**Arms.** Each soldier's arm switches one thing off for him alone. Two shipped squads and one of Arma's handling fight in every mission.

| Panel | Arms beside two shipped squads and Arma's handling |
| --- | --- |
| P1 | Reactive Cover off · no stance orders · both · no fire task and no bursts · no suppression level · Fight From Cover on |
| P2 | no run to cover, but ducking and staying · run without a hold · no direct hop · no aim or spotting penalty · no voluntary action, Halt Cover or alertness from gunfire · everything off |
| P3, at 200 m | two squads with Fight From Cover · Reactive Cover off · no stance orders · both · everything off |

P1 and P2 get 128 missions each, P3 also 128. Later panels take the pairs that these point to.

**What will count**

- **Frame floor.** A mission below 55 fps (60 fps runs) or 27 fps (30 fps runs) is left out, and more missions are added before the result is read.
- **Control.** The two shipped squads of a mission are compared as if they were two arms. Their difference must lie within two standard errors of zero.
- **A switch is a cause** if switching it off changes deaths a soldier by at least 0.10 or kills by at least 0.32 (a quarter of the gap each), at three standard errors or more. Between two and three it is a lead and needs a second run. Expected standard errors are 0.035 deaths and 0.14 kills, so a cause smaller than a quarter of the gap will not be found.
- **Everything off must equal Arma's handling:** within 0.10 deaths and 0.32 kills, and within two standard errors. If it does not, something else acts, and that is the next question.
- **Squads that turn back** are counted from their positions and never averaged with the rest.
- **For the mechanism:** rounds a soldier in the first 10 s, time on a cover run, and the rate of hits a second in each state. These explain, they do not decide.

**For Fight From Cover** the marks of its own record (`docs/plans/contact_posture.md` on `claude/close_contact`) stand: at 200 m at least 0.36 more kills beyond two standard errors with no more deaths. At 80 m it holds if it loses neither. These clean missions replace the earlier figures.
