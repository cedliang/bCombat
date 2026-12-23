# Covering fire from individual decisions

[Coordination and voluntary actions](../decision_roadmap.md#3-work-programme) · Two prototypes, both measured, neither recommended for merge · 24 December 2026 · Work `claude/covering_fire` (base `c95a855`) and `claude/covering_fire_volume` (base `67a037c`)

## Second attempt: fire at the remembered place

Branch `claude/covering_fire_volume`, base `67a037c` (v1.29). The first prototype below found almost nobody to recruit, because a soldier who has lost sight of the enemy fired nothing. [Fire at an enemy out of sight](../research/unseen_fire.md) found one command that does fire for him. This attempt lets him cover a run with it.

### What counts, written before the measured run

**The run.** `bench_covering_fire`, scenes `screened` (170 m) and `screened_close` (90 m), where reeds hide the settled soldiers and the enemy from each other and the runner stays in the enemy's view. Two comparisons run side by side at the same time: `67a037c` against this branch, and `67a037c` against itself. 22 repeats a side, each in a fresh mission, in random order, about 170 crossings a side and scene. Each comparison is split into two halves of 11 repeats with different order seeds, because the queue had no room for one run of eight servers. The halves are pooled. Crossings in which the enemy never fired (`contact` 0) are left out on both sides.

**The unit** is the pair of missions with the same repeat number: the mean over the crossings of one against the mean of the other. A difference counts at three standard errors over the pairs with nine of ten pairs on its side, or at three standard errors here and in the same direction at two or more in a second run. The same difference in the same-build comparison must stay under two.

**Success needs all of these**, in `screened`, with `screened_close` not pointing the other way at two standard errors:

1. *He fires.* Covering rounds pass the enemy: `cNear` at least 3 a crossing, and all the squad's passes (`sNear`) rise.
2. *The enemy fires less.* `eShots` in the window falls.
3. *The runner is better off.* `eNear` falls, and `hits` do not rise.
4. *Nothing is given up for it.* In the plain scenes (`flank`, `close`, `forward`, a separate run with its own same-build comparison) neither `sShots` nor `sFiring` falls.
5. *Nobody is endangered.* `ffCover` is 0 in every crossing of every run.
6. *The price is bearable.* No more than one magazine (30 rounds) a crossing for the whole squad in covering rounds.

**Failure whatever else improves:** one covering round whose line passes within 1.5 m of a friendly, or `eNear` or `hits` higher by the rule above.

**A clear negative:** 1 holds, and 2 or 3 does not. The squad then spends ammunition on fire that does not protect the runner, and the change should not be merged for its purpose.

**What the run can see.** From the spread in a trial of 30 crossings, three standard errors are about a fifth of the enemy's rounds, a quarter of the runner's near passes and two fifths of his hits. A smaller effect stays open.

### What was built

A settled rifleman whose threat is out of his view now takes a burst at the place he remembers, for the length of the run, instead of an ordinary burst that fires nothing. Everything before that choice is the first attempt's: the cue, the voluntary comparison and its scores, the permissions, the ammunition, the rest.

| Question | Answer |
| --- | --- |
| Where does he aim? | At `targetKnowledge`'s position of an enemy he still remembers (`perceived_contact`), raised to a metre above the ground. Never at the enemy himself: the command's object form aims at where the man really is. |
| When may he? | He stands in formation or in the STOP of his own cover hold, does not lean, and holds a rifle. The line is open to rounds up to 6 m short of the place and to the eye up to 25 m short of it, or the engine drops the command. No enemy he may fire at is in view. All the first attempt's hard permissions hold. |
| Who is kept off the line? | Every protected friendly of his group and any other within 60 m, seen or not: 1.5 m beside the muzzle and 7 cm more per metre (8.5 m at 100 m), on to 30 % past the place. The runner's way keeps a further 1.5 m. Checked before the burst and every 0.1 s during it. A ray along the line catches a man further out before the burst, not during it. |
| How long? | The rest of the run, 8 s at most. |
| What ends it? | The run's end, the runner down or still for a second, a friendly near the line, an enemy in view, no round after 3.5 s, the engine dropping the command, or any reaction, order or cover move of his own. |
| How does it end? | The engine offers no order that stops the command, so his own combat mode goes to BLUE until the command has gone (0.14 s or less in 422 endings by probe) and then back. The STOP of a cover hold, which the command replaces, is given again. |
| Who owns it? | The burst record every suppressive burst uses, with `bcombat_covering_point` beside it. See [command ownership](../command_ownership.md). |

Machine gunners are left out: one round in twenty flies far off the line while they change posture.

**Tests.** `test_covering_fire_point` covers the refusals (a closed line, reeds beside the shooter, a friendly in the wider corridor, an enemy in view, a machine gun, an order), the burst and its line, the return of the hold's STOP, a cover move of his own taking over, the group's hold-fire order during a burst, and an enemy coming into view.

### Results

**Outcome: by the rules above a failure, and nothing to merge.** Covering rounds do reach the enemy. His fire falls by about an eighth in both scenes, which is less than the run can tell from chance at 170 m. One covering round in 2,336 passed a squadmate at 0.73 m, and that alone fails it. And in whole fights nobody ever takes the chance: in 20 fights of 24 against 24, with 720 runs to cover of 12 m or more, not one such burst was fired.

**The scenes with a hidden enemy.** Branch `709b1b4` against `67a037c`, runs `ab1-cc9d3f75ccec` and `ab1-8178b3fdbedd`. Master against itself at the same time, runs `ab1-183543f79d58` and `ab1-7712c8bee3a0`. 22 pairs of missions a scene and comparison, 176 crossings a side. The enemy fired in 139 and 149 of them (170 m) and in 166 and 170 (90 m). All at 30 frames a second (`ratiomin` 0.91 or more). Means a crossing, difference in standard errors over the pairs (SE), pairs on its side:

| | 170 m: master → branch | SE, pairs | same build | 90 m: master → branch | SE, pairs | same build |
| --- | --- | --- | --- | --- | --- | --- |
| Soldiers covering at a remembered place | 0 → 1.2 | | | 0 → 0.9 | | |
| Covering rounds (`cShots`) | 0 → 6.3 | | | 0 → 7.5 | | |
| of them passing an enemy (`cNear`) | 0 → 5.5 | +16, 22/22 | | 0 → 6.6 | +11, 22/22 | |
| All the squad's rounds (`sShots`) | 13.6 → 17.5 | +3.3, 16/22 | +1.1 | 35.2 → 36.3 | +0.7, 12/22 | +0.4 |
| All its rounds passing an enemy (`sNear`) | 7.2 → 11.8 | +5.8, 21/22 | +1.6 | 19.5 → 24.1 | +5.0, 19/22 | +0.9 |
| Enemy rounds (`eShots`) | 27.7 → 24.4 | −1.8, 13/22 | −1.4 | 27.7 → 24.2 | −3.0, 18/22 | +0.3 |
| Enemy rounds passing the runner (`eNear`) | 13.3 → 11.3 | −2.3, 16/22 | **−2.1** | 7.1 → 6.0 | −2.3, 15/22 | −0.5 |
| Hits on the runner (`hits`) | 2.9 → 2.5 | −1.2, 12/22 | −0.7 | 1.4 → 0.9 | −2.5, 13/22 | −0.4 |

**The plain scenes.** Seven pairs a scene, branch run `ab1-7a939640411a`, same-build run `ab1-7c80a3d62410`. Covering rounds a crossing: 1.2 (`flank`), 0.9 (`forward`), 0.7 (`close`). The squad's own rounds and the number of soldiers firing do not fall: 19.9 → 23.6, 19.1 → 19.3 and 29.9 → 30.3 rounds, 2.7 → 3.0, 2.4 → 2.5 and 3.2 → 3.2 soldiers. Seven pairs would only show a fall of about a third to a half of the rounds. Nothing about the runner moves by more than 1.8 SE, and the same build against itself moves his hits by up to 2.7.

| Criterion | Result |
| --- | --- |
| 1. He fires | **Met** in both scenes. |
| 2. The enemy fires less | **Not met** at 170 m (−1.8). At 90 m −3.0 with 18 pairs of 22, where the rule asks for 20. |
| 3. The runner is better off | **Not met.** `eNear` falls by 2.3 SE where the same build against itself falls by 2.1. Hits do not rise. |
| 4. Nothing given up | No fall seen, weakly tested. |
| 5. Nobody endangered | **Failed**: one round, below. |
| 6. The price | Met as a mean (6.3 and 7.5 rounds). Six crossings of 319 took more than 30, the most 40. |

**What to make of the enemy's fire.** It points the right way in both scenes, and the size agrees (−12 % and −13 %). Taken together the two scenes would make about 3.5 SE, but that sum was not planned, and at 170 m the fall shrinks to 4 % when the crossings without contact are counted too. So there may be a real effect of an eighth, and this run does not establish it. It is what the [fire-effect study](../research/unseen_fire.md#review-of-the-fire-effect-study) leads one to expect: the enemy is already under the squad's fire before the run begins, and more fire on such a man buys little.

**The round that passed a friendly.** Run `ab1-cc9d3f75ccec`, mission `head-s2`, `screened_close`. A squadmate 23 m in front of the shooter, walking at 1.2 m/s, was 0.73 m from the round's line. The burst's corridor reaches 3.2 m to either side there and is checked ten times a second, so he can hardly have been in it. From the positions (*inferred*, the burst's own line was not logged), the round left at 1° to 7° towards the western enemy, while the enemy nearest the runner lies at 14°. In its first two seconds a burst may send a round at the soldier's last target while he turns, up to 29° off by probe. The corridor is drawn along the burst's line and does not watch where the rifle points during the turn. The soldier would probably have fired the same round without the burst: lines within 1.5 m of a squadmate from all fire were 73 on master and 59 on the branch, and 78 and 105 between two copies of master. (A round fired in the tenth of a second in which a burst is being ended counts there and not as a covering round.) But the rule was written to leave no room for that. Whoever takes this up again must keep the whole sweep from the rifle's direction to the place clear of friendlies.

**In whole fights nobody does it.** [`fight.sh`](../research/probes/unseen_fire/fight.sh) runs the teamfight benchmark with a watcher and the branch on both sides. Eight fights each in runs `ab1-053dee021276` and `ab1-e943a36db8f4` (VR broken ground and village), four in `ab1-aa95214e2426` (Altis, Sofia).

| | 16 fights on VR | 4 fights on Altis |
| --- | --- | --- |
| Runs to cover of 12 m or more | 579 | 141 |
| Bursts at a remembered place | **0** | **0** |
| Refused because the line to the place is closed | 136 | 18 |
| Refused because an enemy is in view | 3 | 2 |
| Refused for a friendly or the runner near the line | 37 | 2 |
| Bursts at an enemy in view, and their rounds | 19, 12 | 1, 3 |

The last twelve of these fights also logged where 91 lines to a remembered place stopped: 67 within three metres of the shooter, 14 somewhere between, 10 not at all. None was closed to the eye alone. So a soldier who has lost sight of the enemy has mostly not lost him behind a bush, as in the benchmark. He sits behind his own cover, and nothing he fires from there leaves it. Of 1,559 looks at a running squadmate 516 got as far as weighing a threat. The others had other business: moving, an order, too few rounds, or heavy fire.

### Verification

- `hemtt check` and `hemtt build --no-bin`: no warnings. `run_tests.py self-test`: pass.
- Full suite `--hc -j 4` on `709b1b4`: 92 of 93 passed, no script errors, `test_hc_locality` passed. `test_attack_cover` failed (K2, a cover move stopped late), one of the tests known to be unreliable on master. Alone it passed 8 of 10 on the branch and 8 of 10 on `67a037c`.
- `test_covering_fire_point` passed 6 of 6 before the suite, and `test_covering_fire` once.
- The other cover and firing benchmarks against `67a037c`, nine benches with two repeats a side (run `ab1-0923ed66f0b2`): no script errors, but no verdict. A fixture check failed on master's side (`bench_cover_hold`, the subject not on his formation slot), so the analyzer gives no combined estimate. Counted separately, both repeats of the branch lie on one side of both of master's in 149 of 550 metrics that vary, where chance gives a third. That shows no side effect and could only have shown a large one.
- Not checked: a burst whose shooter changes machine in the frame or two of its end (he could be left holding fire), a hosted game with players, and terrain with much vegetation other than Sofia.

### Recommendation

**Do not merge, and close covering fire as an answer to a squadmate's run.** The missing piece of the first attempt, fire without a view, now exists and works. It does not change the verdict: in the benchmark the enemy was already under fire and little more was gained, and in a fight the soldier who could give it nearly always sits behind something his rounds do not pass.

Worth keeping from the branch without its behaviour: the [research note and its probes](../research/unseen_fire.md), and `bench_covering_fire`.

**Try again only if** a soldier first gets a reason to rise or step out of his own cover to fire at a place he remembers. That is a question about the peek, not about covering fire. It would need the corridor to cover the turn as well (above).

### If someone wants to see it

In the editor, an AI-led squad of riflemen in COMBAT in a line behind low walls, one enemy 90 to 170 m off behind a low wall with a tall bush close in front of him, and one squadmate in the open who has 30 m or so to run to cover. Turn on bCombat's debug log at level 40 and filter for `covering`. Within a second or so of the run, a rifleman who cannot see the enemy should turn to where he last knew him and fire a steady round a second until the runner is in cover (`covering burst … at=remembered place`, then `covering end` and `covering point ended`). Signs that it has gone wrong: rounds past or across a squadmate, a burst that goes on after the run, a soldier who stays silent afterwards (his own combat mode left at BLUE), or one who does not move when ordered during the burst or just after it. In an ordinary mission expect to see nothing.


## First attempt: a burst at an enemy in sight

### Decision and scope

The question: when one soldier crosses open ground under fire, can his settled squadmates choose for themselves to fire on the enemy who can see him, and does that help him? Today bCombat has partial pieces. A squadmate's fire raises the score of a lull burst, and a covered rejoin waits for a squadmate's fire. Nothing makes a soldier fire *because* a squadmate is running.

The change would be justified if, in a controlled scene, the squad's fire on the threat rose during a crossing, the enemy's fire at the runner fell, and the runner was hit less, with no round endangering a friendly. Fratricide or a line-of-fire violation is a failure whatever else improves.

What stays unchanged: no soldier is told to cover another, nothing is stored on the group, no skills, accuracy, damage or loadout change, and the hard permissions stay hard (hold-fire combat modes, `disableAI` FIREWEAPON, TARGET, AUTOTARGET and SUPPRESSION, player-led groups, captive, fleeing and incapacitated soldiers).

**Outcome.** The prototype works as designed and passed its guards, but it did not measurably help the runner. In this scene the squad's existing fire already comes close to what the engine can deliver. The enemy's fire at the runner did not track the squad's fire at all. The lever that would let covering fire matter is how the *receiving* soldier responds to suppression, not who decides to shoot.

## Evidence before implementation

**Scene.** [`bench_covering_fire`](../../tools/test_harness/bcombat_test.VR/bench/bench_covering_fire.sqf), two scenarios with four squads of six each. Four settled soldiers (TL, AR, two riflemen) stand behind low concrete barriers in a line. Three east riflemen behind barriers 170 m north are PATH-locked. Two movers wait behind a wall at the east end. Both sides know each other from the start. At 20 s and 45 s one mover gets the same bCombat cover task on both builds, so only what the others do differs. The east riflemen are shown the runner and told to target him. One row per crossing, a 14 s window from the order, and a 14 s pre window for the squad's fire with nobody running.

- `flank` runs 40 m east along the line, away from every settled soldier's line to the enemy.
- `forward` runs about 35 m forward and left, across the front of the eastern settled soldiers.

Only the movers take damage. The bench counts hits through `HandleDamage` and `HitPart`. Near passes use Arma's `Suppressed` event. Danger to friendlies is measured geometrically: for each west round, how close its initial line passes the chest of another squad member within 400 m (`ffLine` under 1.5 m). This ignores walls, so it is an upper bound. `cShots`, `cNear` and `ffCover` count only rounds fired while the shooter holds a running covering burst.

**Master base rates (confirmed).** A/A on `c95a855`, run `ab1-6f6cb4172c74`, two repeats a side: 56 of 64 crossings had contact. Means over contact crossings (`base` side / `head` side of the same build):

| Metric | flank (n 16 / 14) | forward (n 16 / 10) |
| --- | --- | --- |
| Took (s) | 11.6 / 11.6 | 12.4 / 12.3 |
| Share of window exposed | 0.50 / 0.56 | 0.55 / 0.58 |
| Enemy rounds fired | 25 / 33 | 27 / 30 |
| Enemy rounds passing the runner | 4.1 / 2.3 | 7.1 / 7.0 |
| Enemy rounds striking the runner (`parts`) | 0.19 / 0.14 | 0.69 / 1.20 |
| Squad rounds, window vs pre window | 22 vs 18 / 22 vs 19 | 27 vs 21 / 26 vs 23 |
| Squad rounds passing an enemy, window vs pre | 11.0 vs 9.7 / 11.6 vs 10.1 | 14.1 vs 11.6 / 12.9 vs 10.2 |
| Settled soldiers firing ≥ 2 rounds (of 4) | 2.6 / 2.8 | 3.1 / 2.5 |
| Settled soldiers holding a suppressive burst | 1.9 / 2.4 | 2.5 / 2.1 |
| Enemy bCombat suppression level (0–100) | 5.4 / 6.3 | 10.1 / 7.0 |

The squad already fires more while a man runs (+20–30 % rounds), and most settled soldiers are firing. The two halves of the same build differ as much as any later effect (for example 4.1 vs 2.3 near passes on the runner), so single runs say little.

Across the 56 contact crossings the squad's near passes on the enemy are uncorrelated with the enemy's near passes on the runner (r = −0.04) and with hits on the runner (r = −0.06). The enemy's suppression level rises with the squad's fire (r = +0.36) but barely relates to his fire at the runner (r = −0.19). Arma's own suppression of the enemy (`getSuppression`) averaged 0.01–0.09. The later runs show the same pattern (r between −0.15 and +0.01).

**Engine probes (confirmed by a VR probe this session, not committed).** A lone `B_Soldier_F` on VR terrain, excluded from bCombat through `bcombat_allowed_units`, was shown an `O_Soldier_F` 80 or 170 m north (`reveal 4`), then set to YELLOW and given each command once. The probe counted `FiredMan` rounds over 8 s, then sent `suppressFor 0` and `doWatch objNull` and read `currentCommand` 4 s later. Rounds in 8 s at an enemy in view:

| Range | Engine alone | `doTarget` + `suppressFor 8` | `doSuppressiveFire` |
| --- | --- | --- | --- |
| 80 m (unarmed enemy in the open) | — | 17 | — |
| 170 m (unarmed enemy in the open) | 9 | 10 | 10 |
| 170 m (armed enemy behind a low barrier) | 10 | 9 | 9 |

At 170 m `suppressFor` adds nothing to the rate of fire of a soldier who is already engaging. `doSuppressiveFire` leaves `currentCommand` reading `Suppress` 4 s after `suppressFor 0` and `doWatch objNull`, so it would need an ownership owner of its own. The probe's hidden-target variant failed to hide the enemy (VIEW stayed 1.0), so the [earlier measurement](../tactical_roadmap.md) that `suppressFor` fires nothing at a bare position stands but is *not* re-verified here. The bench agrees with it (below).

**Hypothesis.** Soldiers who are not firing during a crossing could be given a reason to, and fire aimed at the enemy who sees the runner should press him. The base rates above already made the second half doubtful.

## Proposed change

**Trigger and knowledge.** Admitting a cover move of 12 m or more (`task_set` → `covering_cue`) schedules, for each local squadmate within 100 m, one look 0.4–0.9 s later (bolder first), retried twice if the runner is not yet up to speed. During ordinary maintenance sweeps a soldier who perceives a running squadmate also weighs covering him. What a soldier may know about a squadmate, chosen for fairness: a man of his own group within 100 m he can see (VIEW > 0.3), or one within 25 m whom he hears and glimpses go. He sees how fast the man runs and which cover he makes for. For the decision *not* to fire, every friendly counts, seen or not.

**Eligible alternatives.** The look is an ordinary `initiative_try` in which only carrying on, recovering and covering compete. The covering option names a threat: an enemy the soldier perceives (`perceived_contact`, fresh within target memory), in suppressive range (50–300 m), in his sight now or within 3 s, that from its *perceived* position can see the runner now or half way to his cover (checkVisibility > 0.3). The nearest such enemy to the runner of the three closest is chosen.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Watching soldier with the threat in view, not fired for 3 s | Covers (14–17) over carrying on (13) | His view is working but unused |
| Same soldier, fired in the last 3 s or firing over cover | Carries on (≥ 17) | He is already engaging |
| Two squadmates already covering that run, seen | Carries on (cover 6–9) | 4 less per coverer, two at most |
| Suppression above 30 + 30 × boldness | Recovers or carries on | Keeps his head down |
| Hold fire, any of the four AI locks, captive, player-led, setting off, Suppressive Fire off | Never covers | Hard permissions |
| Magazine a third full or less, or no spare of it | Never covers | Ammunition bound |
| Moving, on an order (`MOVE`, `STOP` not his own hold), scouting, outside detail range | Never covers | Orders > formation > initiative |
| Any friendly in the burst's corridor, or the runner's way crossing it | Never covers | Line-of-fire safety |

**Corridor.** The burst's line runs from the muzzle to 30 % past the aim point. No friendly may stand within 0.75 m of it at the muzzle, widening by 2 cm per metre (2.75 m at 100 m). The runner's straight way to his cover must keep a further 1.5 m clear. Every member of the group and any other friendly within 60 m counts. A FIRE-LOD check (`lof_eval` with its new `_always` argument) catches anyone further out whatever the line-of-fire setting.

**Executor and ownership.** The winner gets the existing fire task at initiative priority with a `covering` record `[runner, end, aim, last moving, start]`. Any reaction preempts it; a reactive refresh deletes the record. `covering_engage` replaces the fire task's engagement for that record. It rechecks every permission, the ammunition, the sight and the corridor, then issues one burst through `bcombat_fnc_suppress` for the rest of the run (distance / 3.5 m/s + 0.5 s, at most 8 s). No new command site. The always-on burst PFH calls `covering_hold` every 0.1 s and ends the burst at once when a squadmate is in the corridor, the runner's next second would take him into it, the runner is down or has stood still for 1 s, or no round has left after 2 s. A soldier then rests 6 s past the burst before covering another run. `bcombat_covering_next` is cleared on locality change. See the [ownership entry](../command_ownership.md#21-inside-the-task-registry).

**Rejected alternatives.** `doSuppressiveFire` is the engine's order to fire on a target or position (whether it fires at a bare position was *not* verified here). It installs a persistent engine `Suppress` command that `suppressFor 0` and `doWatch objNull` do not clear (probe), so it would fight cover STOPs and formation. A group-level "cover me" request is an anti-goal. Covering any enemy the soldier knows, not only one in sight, was the first prototype. Its bursts fired almost nothing and stopped the soldiers' own engine fire (below).

**Reverse signal (sketch, not built).** A soldier weighing a crossing could count squadmates whose fire he perceives on his threat as lower exposure: men within 25 m or in view whose `bcombat_fire_time` is under 2 s old and whose fire task or assigned target is that threat. A modest discount, for example exposure × (1 − 0.25 × min(n, 2)), in the cover choice's crossing cost. Given the result below, this should wait until fire on the enemy is shown to reduce his fire at a runner. Otherwise it would teach soldiers to run into fire that does not protect them.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Characterise existing behaviour | `bench_covering_fire` (commit `2d37c95`) | A/A above |
| Mechanical preparation | `bcombat_fnc_lof_eval` `_always` argument (`6a121fc`) | Existing callers unchanged |
| Behaviour change | [covering.sqf](../../addons/main/lib/covering.sqf), `initiative_try`/`voluntary_commit`, `task_set`, `task_fire_engage`, `task_fire_refresh`, `suppress_burst_tick`, `may_give_covering_fire`, setting `bcombat_allow_covering_fire` (`df5f81d`) | `test_covering_fire`, `test_settings_init`, A/B |

[`test_covering_fire`](../../tools/test_harness/bcombat_test.VR/tests/test_covering_fire.sqf) covers the corridor geometry, which squadmates are perceived, the runner's way across the line, 15 guards taken in one frame during one run (hold fire BLUE and GREEN, the soldier's own BLUE, the four AI locks, captive, both settings, no spare magazine, a friendly in the lane, a soldier who has just fired, the rest, suppression), the positive case (initiative priority, not reactive, fires during the run, ends when the runner is in cover, leaves no forced speed, lock, STOP or suppressive window), a squadmate stepping into a running burst's lane (ends within 0.6 s), and each reason the watch ends a burst.

## Results and handoff

**Prototype 1** (any known enemy, score 14 + 6 × view). Run `ab1-d69ef6d748b5`, four repeats a side, contact crossings base/head: flank 28/22, forward 28/24. About one settled soldier covered each crossing (0.95, 1.12) but his bursts fired 0.5 rounds a crossing. The squad fired *less* while a man ran in forward (19 vs 27 rounds), because covering soldiers gave up their own engine fire. Hits on the runner did not fall (forward 1.33 vs 0.82 `parts`). Debug of a later run showed half the bursts started on an enemy out of sight. This matches the engine fact that `suppressFor` needs an engageable target.

**Prototype 2** (the design above: threat in sight within 3 s, a burst that fires nothing ends after 2 s, score 14 + 3 × view so an engaging soldier carries on). Run `ab1-9f5a6c289cf3`, four repeats a side, analyzer review in the run's own folder. Contact crossings base/head: flank 30/26, forward 24/26.

| Metric (mean per contact crossing) | flank base | flank head | forward base | forward head |
| --- | --- | --- | --- | --- |
| Settled soldiers covering | 0 | 0.54 | 0 | 0.54 |
| Their rounds while covering (`cShots`) | 0 | 0.27 | 0 | 0.15 |
| Squad rounds in window | 21.7 | 20.9 | 23.0 | 21.2 |
| Squad rounds passing an enemy | 11.0 | 10.8 | 13.3 | 9.8 |
| Enemy rounds passing the runner | 3.3 | 3.4 | 9.0 | 8.4 |
| Enemy rounds striking the runner | 0.47 | 0.54 | 1.12 | 1.46 |
| Share of window exposed | 0.51 | 0.53 | 0.54 | 0.53 |
| Took (s) | 11.5 | 11.6 | 11.8 | 11.6 |
| Lines within 1.5 m of a friendly, all / while covering | 0.00 / 0 | 0.38 / 0 | 0.62 / 0 | 0.69 / 0 |
| West rounds striking a west soldier | 0 | 0 | 0.08 | 0.04 |

The bursts no longer cost the squad fire, but they still fire almost nothing at 170 m. The debug run `ab1-d02be28ba5e6` (one repeat, both sides the prototype, 17 covering bursts) shows why. Eight started with the enemy in view, nine with him seen within 3 s but hidden. Five ended for firing nothing, one for a squadmate near the line, one at revalidation. Eight more offers were refused for the corridor. In the guard test at 80 m a covering burst fired 18–21 rounds in 8 s.

**Close range.** A third scenario, `close`, repeats `flank` with the enemy at 90 m, where a burst fires about twice as fast. Run `ab1-0a8986fa7f64`, four repeats a side, contact in all 32 crossings on each side, base/head:

| Metric (mean per crossing) | base | head |
| --- | --- | --- |
| Settled soldiers covering | 0 | 0.19 |
| Their rounds while covering | 0 | 0.09 |
| Settled soldiers firing ≥ 2 rounds (of 4) | 3.28 | 3.34 |
| Squad rounds in window / pre window | 31.6 / 29.0 | 33.6 / 27.7 |
| Squad rounds passing an enemy | 17.3 | 18.9 |
| Enemy rounds passing the runner | 4.2 | 4.9 |
| Enemy rounds striking the runner | 0.31 | 0.38 |
| Settled soldiers' suppression level | 44.5 | 51.4 |
| Enemy suppression level | 25.0 | 21.5 |
| Lines within 1.5 m of a friendly, all / while covering | 0.09 / 0 | 0.12 / 0 |

Here the squad's fire does go with less enemy fire on the runner: across the 64 crossings, near passes on the enemy against near passes on the runner r = −0.41, against hits r = −0.30 (correlation, not a measured cause). But the squad is already firing: three of four settled soldiers fire in the window, and those who do not are mostly suppressed above the covering gate (their level averaged 45–51). Covering was chosen in one crossing in five and added almost no rounds.

**Evidence for.** The decision is cheap and fair, preempted by any reaction, and every guard holds. Over the 158 prototype crossings with contact that tagged covering rounds (runs `ab1-d69ef6d748b5`, `ab1-9f5a6c289cf3`, `ab1-d02be28ba5e6`, `ab1-0a8986fa7f64`), no round fired during a covering burst, by a settled soldier or a mover, passed within 1.5 m of a friendly. The settled soldiers fired only 47 such rounds, so this safety evidence is thin. The corridor rule did refuse offers in both scenes. Arrival times are unchanged.

**Evidence against.** No measured effect on the runner at either range, inside the noise of the A/A. A covering soldier at 170 m fires no faster than the engine alone. Soldiers able to see the threat are mostly firing already, and those who are not mostly cannot see it. Most importantly, in every run the enemy's fire at the runner is independent of the squad's fire at the enemy. Covering fire can only emerge as an effect once suppression changes what the receiving soldier does at realistic volumes: here his bCombat level averaged 4–10 of 100 and Arma's own suppression 0.01–0.09. bCombat's own fire responses start far higher: return fire narrows above 35 and 50 (`react_return_fire`), and a peek ends above 65.

**Inferred, not confirmed.** Arma's `Suppressed` event appears not to fire for friendly rounds (no friendly near pass was ever recorded, yet geometric near lines were). The ownership of `doSuppressiveFire` past 4 s was not followed further.

**Other benchmarks.** The full `ab --base c95a855 --head .` run (`ab1-625ac35eb942`) was stopped by a session time limit with about three quarters of the benches done and produced no report. A targeted run of the twelve benches a cover move can reach (`ab1-e147162dda49`: contact loss, lull, successive cover, cover launch, fighting from cover, halt cover, contact, attack, attack authority, attack codex, steady travel, covering fire), one repeat, had no fixture failures or script errors. The analyzer review of its 1231 metrics found changes in both directions in `bench_attack` (`attack_red_heavy` 4.5 vs 2 survivors, `attack_red_damage` 0.30 vs 0.07 share of contact lost) and a large drop in west fire in `bench_lull/teams_200m_yellow` (23 vs 45 rounds a soldier), all from one repeat with no A/A. Three repeats of `bench_lull` (`ab1-963846172402`) showed west firing less in four of five scenes (for example `teams_150m_red` 37 vs 48 rounds, lower in 3 of 3 repeats). A same-build control, the branch with the setting's default off against the branch with it on (`ab1-13a3efadbc65`, `teams_150m_red` and `opposed_red`, three repeats), showed no loss from covering fire: 35 rounds on vs 36 off and 32 vs 28, and less idle time with it on. The off build itself fired 36 rounds in `teams_150m_red`, so the drop against master is the spread between runs on a loaded host. The remaining attack differences have not been repeated.

**Verification.** `hemtt check` and `hemtt build --no-bin`: no warnings. `run_tests.py self-test`: pass. Full suite `--hc -j 4` on `df5f81d`: 73 of 92 passed and `test_hc_locality` passed, but the run failed. One shard (S4) collapsed: 17 of its 23 tests failed because soldiers never started walking ("no hop (busy animation)", cover moves timed out), and the shard took 723 s against about 400 s for the others. The host was running about ten other agents' containers. `test_fire_bearing` failed on S3, and all 111 RPT script errors come from its own test script after the failure (undefined `_t1`, `_actual` in the test). `test_initiative` failed once. Reruns: the 17 S4 tests together on the branch, 17 of 18 passed (`test_ownership_rules` once, a stalled hop). `--repeat 10` on the branch: `test_initiative`, `test_initiative_guards`, `test_fire_bearing`, `test_ownership_rules` 10/10 each. On master `c95a855`: `test_initiative` 7/10 (the same "attack-fire: got suppress"), the others 10/10. `test_covering_fire` 10/10. A clean full run is still owed.

**Playtest notes (if the maintainer wants to see it).** Only a bCombat cover move cues covering fire, not a player, Zeus or waypoint move. Scene: an AI-led squad in COMBAT in open ground with scattered cover 15–40 m away, under fire from a few enemies in cover 60–150 m off, so that soldiers dash to cover far enough away. To follow the decisions, enable bCombat debug logging with level 40 and filter the RPT for `covering` (`covering burst`, `covering end … reason=`, `covering lane-blocked`). What to see: within a second of a soldier breaking cover, a squadmate who was only watching turns to the enemy nearest the runner and fires steadily until the runner reaches cover, then stops. Signs of failure: a round past or across the runner or a squadmate, a soldier who stops firing at a target in view to "cover" with no rounds, a burst running on after the runner stops, or covering in a player-led squad. Under 100 m a burst out-fires the engine (17 rounds in 8 s at 80 m), so that is where any effect should show.

**Recommendation.** Do not merge as a default-on behaviour. The decision finds almost no one to recruit. At 170 m the enemy's fire at the runner does not follow the squad's fire. At 90 m it may, but three of four soldiers are already firing and the rest are pinned. The soldiers it could add are those who know where the enemy is but cannot see him now, and for them `suppressFor` fires nothing. The prototype is safe and small. It is on by default on this branch for a playtest; merged, it should ship off. Two questions would decide whether to come back to it:

1. **The receiving side.** How does an enemy's fire at a runner change with the near passes he takes, through Arma's suppression and bCombat's level? Is bCombat's response to a steady stream of near passes too weak at 100–200 m (levels of 4–10 here)?
2. **Fire at a remembered position.** Does `doSuppressiveFire` fire at a bare position, and can its persistent `Suppress` command be owned and ended cleanly? Only that would let a soldier without a current view cover a run.

If either answer is yes, revisit covering fire, which is already built, and the reverse signal.

**Next action** — Last verified tip on `claude/covering_fire`, see the change description. Outstanding: a playtest; the two questions above; re-verify the bare-position fact with a probe that actually hides the target (this session's probe left it in view).
