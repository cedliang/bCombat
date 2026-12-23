# Close contact: why bCombat loses men and kills at 80 m

[Research queue](README.md) · 24 December 2026 · Branch `claude/close_contact` from `883316b`, whose `addons/` is `master` at `710a18a` plus two experimental settings, both off · In progress

## Question

At 80 m behind low walls, a bCombat squad caught walking by three ambushers kills fewer of them than the same squad under Arma's own danger handling, and loses more men ([first measured](../plans/contact_posture.md#3-does-it-hold-beyond-this-scene-the-fight-does)). Which of the things bCombat does to a soldier in the first minute costs the lives and the kills, and what would he have to do instead?

## What the first logs already say

Read from the 32 missions of the contact-posture work (`E60`, `E30`, build `04672d8`), before any new run.

- **Those missions fought three waves on ground 60 m apart, and shipped bCombat did worst on fresh ground.** In first waves only, Arma's handling kills 1.28 ±0.19 more of the three and loses 0.40 ±0.06 fewer a soldier. In all waves together it was 0.80 and 0.25. *Why the ground matters is not known.* The study of plain-Arma arms on `claude/true_arma_arms` found the same trap. Every new panel here fights one wave a mission.
- **It is a race for the first ten seconds.** In seconds 2 to 5 Arma's squads fire 3.9 rounds a soldier against 1.4. By second 10 they have killed 2.0 of the three against 1.1. In the first 5 s the deaths hardly differ (0.04 ±0.03). Five sixths of the extra dead fall later, to ambushers who should have been dead.
- **Half the shipped dead died on a cover run** (51% of 629), and more than half of those while standing still or under 1 m/s in it. The barrier is 6 m away. A run lasts 2.7 s in the median, with little movement in its first 1 to 2 s and 0.1 rounds fired. 30% of the runs that begin in the first second end in death.
- **Without Reactive Cover they lie down instead,** at 0.6 s in the median. Lying in the open at 80 m they are hit as often as Arma's kneeling men (0.27 against 0.23 times a second) and fire more slowly (1.3 against 2.2 rounds a second).
- **In the same posture with a view, shipped soldiers fire nearly as fast as Arma's** (1.8 against 2.2 rounds a second on one knee).

## Plan, written before the runs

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

**For Fight From Cover** the marks of [its own record](../plans/contact_posture.md#1-is-the-fight-won-again) stand: at 200 m at least 0.36 more kills beyond two standard errors with no more deaths. At 80 m it holds if it loses neither. These clean missions replace the earlier figures.
