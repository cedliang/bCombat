# Holds and places

[Research queue](README.md) · Draft, last updated 2026-12-25 · Tested ref `27917665`, held fights of `0522841` · Fixture ref `claude/holds_groundwork` · [probes and replays](probes/holds_and_places/README.md) · [draft plan](../plans/blind_hold_return.md)

Three questions asked before any work on what a soldier does when his cover hold has gone blind. No code of the mod was changed.

## Handoff

Written on 25 December 2026 when this assignment was passed to another contributor. Everything below this section is the report as it stood: a complete draft, its figures checked against the readers' output, not yet reviewed by anyone. The [draft plan](../plans/blind_hold_return.md) is likewise unreviewed. No code of the mod was changed, so no test tier was run. `HELD` below stands for the folder of the 138 held fights and `RAW` for the `tmp/` folder of the worktree this work was done in. Neither is in git; the coordinator has both locations in the handoff message.

### (a) Finished, with the command that gives each figure

`P` is `docs/research/probes/holds_and_places`. The [probe guide](probes/holds_and_places/README.md) has the full commands for making the runs. These read them.

| Part | Command | Figures it gives |
| --- | --- | --- |
| Holds in 138 held fights of build `0522841` | `python3 -I P/held_holds.py HELD --glob 'base-s*.log'` | 6,719 holds, 48.7 a fight. No view by the observer's test in 51% (broken ground) and 67% (VR village). Blind seconds 77% and 91% of seconds held. Blind holder fires in 18% and 11%, rises in 2%. Blind holds that end as "threat lost": 982 and 671; a squadmate had a view in the last 3 s in 80% and 71%; in the next 10 s 76% and 79% walk more than 3 m, 9% are hit, 4% and 3% die |
| Calibration lanes and ray normals | `python3 -I P/read_places.py RAW/out/lanes_final/*.rpt` | All 26 built places named as built. Normal off the true face: houses and containers on VR 0 to 0.1°, walls under 2°, rocks 3.5° on average and 15.8° at worst; on Altis houses 3.9° and 10.4°, walls 6.2°, rocks 7.7° and 15.3° |
| Dry run in 88 fights | `python3 -I P/read_holds.py RAW/holds_runs/ab1-9f196319beae RAW/holds_runs/ab1-cb0bb399d1e7` (VR, grids 1 and 2), `... ab1-e24c8a52952b ab1-2f07cba3985a` (Altis, grids 1 and 2) | Edge to fight from within 2.5 m at 49% (VR broken ground), 52% (VR village), 11% (Altis village) of hold starts. What the place offered at blind "threat lost": a view from where he is by a rise 27%, 20%, 1%; an edge 20%, 18%, 3%; a few metres unseen 36%, 37%, 16%; none or no place 13%, 22%, 72%. Squadmate saw an enemy himself within 10 s: 93%, 94%, 85% |
| Wall profile, cover ends, one kind a hold | the same reader on the second grid alone (`ab1-cb0bb399d1e7`, `ab1-2f07cba3985a`); the first grid has no wall profile | Cover ends within 2.5 m at 81%, 85%, 56%; the place shows from such an end at 66%, 57%, 16% |
| What a squad knows | `python3 -I P/read_knowledge.py RAW/out/knowledge2/* [--raw]` | 14 configurations, 30 missions, all passed. Squadmate has the spotter's place in the same sample, 0.1 m off; other squads nothing; a heard shot sets the sight time within about 50 m; flags dropped 360 s after the last sight renewal, at 404.2 s with the mod and 404.4 s without |

Copies of the readers' output are in `RAW/out/`: `held_holds.txt`, `holds_vr_both.txt`, `holds_altis_both.txt`, and one file a grid.

### (b) Half done

- **Draft plan.** Written in full from the template, never read by anyone else. Its numbers come from this report. Its build order and the six decisions for the maintainer are proposals.
- **Row in the research queue.** Added, with the state "draft".
- **Report.** Complete as a draft. Not done: a second reading for plain words, a link check, and a check that every figure in "Answer" is repeated in "Results" with its count.
- **Which gate refuses today's rise.** Not started. The dry run counts what the place offered; it does not say why the mod did not take it. The plan's first step, a trace, answers that.
- **Probe cost.** Measured (0.8 to 8.7 s of rays in a 150 s fight, longest single measurement 74 ms). Its effect on the fights was not measured against fights without the probe; only `simWall` 1.00 and the frame rate were checked.

### (c) Tried and given up, and why

- **The moving-start fights as a source for the first question.** Their records hold cover requests, no sighting and no end of a hold. Not usable.
- **A peek count from the observer's task code.** During a hold the code is always "hold", so a rise shows only as a change of stance. `held_holds.py` counts a standing frame after a kneeling or lying one. That is an upper bound.
- **"No sighting of his own for 10 s" as the meaning of "threat lost".** Wrong. The rule reads the hold's threat, or else the nearest known enemy, and the engine's sight time is also set by a heard shot. Groups in `read_holds.py` are therefore formed by the observer's test, with the soldier's own knowledge beside it.
- **`targets [false, 0]` and `targetsQuery` with the enemy as first element.** The first lists every soldier from the start, the second names the target to leave out. The first knowledge grid (`RAW/out/knowledge`) has these two columns wrong and no clock line; its other columns agree with the second grid.
- **The face under the ray from the cell before the view cell.** It grazed the side wall and gave "corner 180°". `edge_faces` takes the face at his own spot when it is the same object.
- **A first pair of fight grids without the wall profile.** Kept as a replicate. Edge shares agree between the grids: 48% and 49%, 55% and 50%, 13% and 10%.

### (d) Findings and hunches not written elsewhere

- The gap between "no view by the observer's test" and "no sighting in his own knowledge" (751 against 388 ended holds on broken ground, 1,500 against 684 on Altis) is, by my reading, mostly the heard shot setting the sight time. Not tested. A check: split the blind holds by whether an enemy fired within about 50 m in the hold.
- "A few metres unseen" counts straight ways to 36 spots at 3, 6 and 9 m. A way round a corner is not counted. "None of these" in a village is therefore an upper bound.
- On Altis the enemy's place is screened by more than the soldier's own cover in 84% of holds. A routine at his own corner cannot give a view there. What it can give is a watch from the end of cover, which is there in half the holds. Whether that is worth a routine is the plan's second decision.
- The place a squadmate reports is exact and does not age for six minutes, and its error figure stays at 0.02 after the enemy has moved 20 m. The error figure is no measure of how old a report is. Only a sight time is, and a squadmate gets none from a report. The plan proposes the squad's youngest own sight time as the clock.
- On a machine that does not own the soldier `targetKnowledge` reads another record. Anything built on this must read where he is local.
- The observer's view test looks at the assigned target and up to three nearest enemies within 300 m, with the reported place within 5 m of the truth. A soldier with a view of a fourth or a distant enemy counts as blind. Size not measured.

### (e) Next steps, in the order I would take them

1. Coordinator and maintainer read the draft plan and settle its six decisions, first whether a squadmate's own sight time may date a report.
2. Build the trace of blind moments with no change of behaviour: at each blind tick and at each "threat lost", which options were eligible and which gate refused each. Run it on the wall lanes, broken ground and the Altis village.
3. Take the comparison at "threat lost" with the options that exist today (stay, rise, the edge walk, leave) and the squad's clock, behind a dev feature, against the same build with it off.
4. Only then the hidden way for a holder, the corner routine in place of the edge walk, and the short rush last.
5. Before any of it is trusted on real ground: a second Altis place, since one village gave all Altis figures here.

### (f) Runs and raw records

No run was stopped. The last one, plain Arma over 420 s, finished and is read above. Nothing is unread.

| Under `RAW` | What | Size |
| --- | --- | --- |
| `holds_runs/ab1-9f196319beae`, `ab1-cb0bb399d1e7` | VR fight grids 1 and 2, 24 fights each, the second with the wall profile | 19 and 20 MB |
| `holds_runs/ab1-e24c8a52952b`, `ab1-2f07cba3985a` | Altis fight grids 1 and 2, 20 fights each, the second with the wall profile | 16 MB each |
| `holds_runs/ab1-a83ebb84af22`, `ab1-252a435f813c` | Pilot fights | small |
| `out/knowledge2/<configuration>/` | The knowledge grid that counts | 30 missions |
| `out/knowledge`, `out/knowledge_discarded` | Superseded knowledge runs | |
| `out/lanes_final` | Lanes with the wall profile, and the Altis normals | 2 missions |
| `runner` | A detached checkout of `27917665` with the probe wired into the two fight scenes. Still registered as a git worktree. Remove with `git worktree remove --force` once nobody needs it | |

## Answer

**1. How many soldiers go blind in cover, for how long, and what would have helped?**

- **Half to three quarters of all holds.** In 138 held fights of 24 against 24 the 48 soldiers hold cover 49 times a fight. In 51% of the holds on broken ground and 67% in the VR village the observer never confirms that the soldier has a view of an enemy. Such a hold lasts a median of 10 s, and blind time is 77% and 91% of all seconds held. In 40 new fights in a village on Altis it is 76% of holds.
- **He does nothing with it.** A blind holder fires in 11% to 18% of holds and stands up from his knee in 2%. With a view it is 77% to 84% and 10% to 28%.
- **Then he is sent back.** 40% to 47% of blind holds end as "threat lost". In the next 10 s three in four walk more than 3 m, a median of 6 to 8 m, 9% are hit and 3% to 4% die. A quarter of those who walked are holding again within 3 m of the old place inside 20 s.
- **His squad was not blind.** When a blind hold ended as "threat lost", a squadmate had seen an enemy himself in the last 3 s in 71% to 80% of cases and in the last 10 s in 87% to 94%. The rule that ends the hold reads the soldier's own clocks only.
- **What the place offered depends on the ground.** On the VR maps something would have given him a view of the place he held for the enemy in four cases of five: a rise in 20% to 27%, a step to an edge of his cover in 18% to 20%, a few metres unseen in 36%. In the Altis village it is little more than one case in four, and a rise in 1%. There the enemy's place is screened by more than the soldier's own cover.
- **Not known:** which of today's gates turned each chance down, and whether a view of the place would have been a view of the man. Toward the enemy's true place every count is lower.

**2. What does a squad know?** Engine 2.22.154089, the same with the mod and without.

- **His own squad: at once and exactly.** A squadmate behind a wall, 10 m or 150 m from the spotter, with or without a radio, has the enemy in his list with the spotter's place in the same tenth of a second as the spotter's first sight, 0.1 m off the truth. The group flag follows 1.6 s later for both, his own flag and `nearTargets` 3.4 s after that. He never gets a sight time from the report.
- **Another squad of his side: nothing.** At 30 m, 300 m and 1000 m its soldiers hold no flag, no place and `knowsAbout` 0. Only `knowsAbout` of the side rises.
- **A heard shot counts as a sighting.** When the enemy fires, a soldier within about 50 m gets a fresh sight time from the first shot without any line to him, his own squad's or another's. The other squad's place for him is then 37 to 58 m off with an error figure of 55.
- **Nothing ages, then all of it goes at once.** The place stays where he was last seen and the error figure stays at 0.02 while the enemy is moved 20 m. The sight time is renewed for 3 to 5 s after the line is lost. 360 s after its last renewal the whole squad loses its flags in the same sample.
- **Read it where he is local.** The machine that owns the soldier gives the same answers on a server and on a Headless Client. A machine that does not own him gives others.

**3. At what kinds of place do soldiers hold, and how often is a corner there to use?**

| At the start of a hold, toward the place he holds for the threat | VR broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| An edge to fight from within 2.5 m: a man's width hidden, room to come out, and the place in view from there | 49% | 52% | **11%** |
| No such edge, behind a low top | 20% | 5% | 9% |
| No such edge, hidden standing too | 29% | 41% | **74%** |
| In the open or hidden in part | 2% | 1% | 5% |
| His cover ends within 2.5 m, whatever shows from there (of those hidden kneeling) | 81% | 85% | **56%** |
| Median step from where he stopped to the edge | 0.75 m | 0.75 m | 1.0 m |

- **On a real map half the holds are at an end of their cover and one in ten at an edge that shows the enemy's place.** In the Altis village something further off screens that place too in 84% of holds behind close cover.
- **Where there is an edge, it is near and it is a corner.** Three in five to three in four are within 1 m of where he stopped. Both sides are about as common. A second face stands round 84% to 97% of the edges that could be measured, and its angle to the first is 70 to 110 degrees in 71% to 92%.
- **The object** that hides him on Altis is a wall or fence for 54% of holds and a house for 19%. The ray's normal is good on houses, walls and containers, fair on rocks close to the hit, and useless on trees and bushes.

## Question and scope

The [work plan](../workpad/workplan.md) proposes that a soldier whose hold has gone blind chooses among fighting from where he is, a step to the edge of his cover, a hidden way to a view, a short rush, and leaving, and that fighting from cover becomes a routine by the kind of place, the corner first. Three things were unknown: how common and how costly the blind hold is, whether the squad's knowledge can stand in for his own, and how often the places soldiers hold at have an edge to use. This report measures them. It builds no behaviour and prices no option.

"Blind" has two meanings here and the report keeps them apart. The **observer's test** says he had a view: his `targetKnowledge` holds a sighting under 3 s old of his target or one of the three nearest enemies, the place it holds is within 5 m of the truth, and a visibility check from his eyes passes at that frame. **His own knowledge** is the sight time of `targetKnowledge` for any living enemy. The second is what the mod's rules read. It is also set by a heard shot (question 2), so it says "seen or heard".

## Prior evidence

- [Leaving cover](cover_departures.md) counted how holds end and what a release costs on v1.27.1. It did not ask whether the soldier could see.
- [Engine knowledge](engine_knowledge.md), v1.25: within a group a screened peer gets the list entry at once, the flags later and never a sight time, and separate groups got nothing in quiet scenes. This report repeats that on the current engine build and adds fire, distance, radios, the side's figure, ageing and a second machine.
- [The first seconds of contact](first_contact.md) and the prototype Fight From Cover (`docs/plans/contact_posture.md` on the branch `claude/contact_posture`) measured blind time behind low walls in an ambush of a squad: 12 s of the first minute, 8 s with the prototype.
- Code read at `27917665`. `bcombat_fnc_cover_exit_reason` ends a hold as "threat lost" when no round has come in for the hold's quiet time and his knowledge of the hold's threat, or else of the nearest enemy he knows, holds no sight or danger time under 10 s old. `bcombat_fnc_opening_age` lets a rise, a lean or a step to an edge be weighed only for an enemy he knows himself, with a sight time under 30 s old and an error figure of at most 2. `bcombat_fnc_anchor_from_knowledge` gives the place he takes the enemy to be, no lower than 1.5 m above the ground there.

## Reproduction

Commands, options and file lists are in the [probe guide](probes/holds_and_places/README.md). All runs: Arma 3 2.22.154089 Linux server in the test container, 60 frames a second, normal speed, mod build `27917665` unmodified or absent.

| Part | Scene | Size | Reader |
| --- | --- | --- | --- |
| Holds in held fights | `bench_teamfight` 24 against 24, 150 s, build `0522841`, frame caps 30 and 60 | 138 fights, 6,719 holds | `held_holds.py` |
| Lanes | 26 built places on VR, normals on VR and on Altis' own objects | 2 missions | `read_places.py` |
| Dry run in fights | `bench_teamfight` on VR and `bench_teamfight_altis`, both arms the same build with the probe | 48 fights on VR, 40 on Altis, 4,411 holds, in two grids | `read_holds.py` |
| Squad knowledge | Seven soldiers and one enemy a field, four fields a mission | 14 configurations, 30 missions | `read_knowledge.py` |

The dry run reads the soldier's owner record, `targetKnowledge` and `bcombat_fnc_get_threat_anchor`, and casts rays. It gives no command and writes no variable of the mod. In every fight `simWall` stayed 1.00, there was no script error, and the probe's rays took 0.8 to 8.7 s of a 150 s fight, 2.7 to 5.4 s on average by scene.

## Results

### Holds in the fights already held

`held_holds.py` over 138 fights of one build. A hold runs from the owner log's "cover holding" to the release, a departure, a new cover request, death or the end of the fight.

| | Broken ground, 63 fights | Village (VR), 74 fights |
| --- | --- | --- |
| Holds a fight | 65.5 | 33.9 |
| No view during the hold (observer's test) | 2,105 of 4,126 (51%) | 1,695 of 2,512 (67%) |
| Length, median and quartiles | 11.7 s, 7.1 to 19.9 | 11.0 s, 7.0 to 17.6 |
| Length of a blind hold, median and 90th | 10.4 s, 32.2 | 10.0 s, 30.5 |
| Held seconds a fight, and the share without a view | 1,032, 77% | 484, 91% |
| Fired during the hold: blind, with a view | 18%, 84% | 11%, 77% |
| Stood up after kneeling or lying: blind, with a view | 2%, 28% | 2%, 10% |
| Blind frames at which a squadmate has a view | 71% | 74% |
| Blind frames at which another squad of his side has one | 85% | 86% |
| Blind frames with a line as he is, by the truth | 2% | 1% |

A blind soldier kneels (89% of blind holds), lies (8%) or stands (3%). The rise is an upper bound: frames are 1.3 s apart, and a last frame can show him standing because he is already leaving.

**How blind holds end.** Broken ground and village: "threat lost" 982 and 671, "max hold reached" 453 and 421, "order resumed" 189 and 290, a new cover request 135 and 75, death 19 and 9. Of holds with a view, 225 and 63 end in death: the soldier who can see is the one who is shot.

| Blind holds that ended as "threat lost" | Broken ground, 982 | Village (VR), 671 |
| --- | --- | --- |
| A fight | 15.6 | 9.1 |
| A squadmate had a view in the last 3 s, the last 10 s | 80%, 94% | 71%, 87% |
| Another squad of his side in the last 3 s | 89% | 89% |
| Nobody of his side | 7% | 9% |
| Next 10 s: walked over 3 m, median | 76%, 6 m | 79%, 8 m |
| Next 10 s: got a view, fired | 69%, 56% | 56%, 49% |
| Next 10 s: hit, died | 9%, 4% | 9%, 3% |
| Holding again within 20 s | 37% | 31% |
| Of those, within 3 m of the old place | 80%, median 1.5 m | 89%, median 1.2 m |
| Of those who walked over 3 m, back within 3 m and 20 s | 25% | 25% |

For comparison, holds with a view that were released: 54% to 57% walked over 3 m and 12% to 14% were hit.

**What these logs cannot say.** They hold no ray from his place, so a rise, a step or a short move cannot be tested in them. That is the dry run below. The logs of the [moving-start](moving_start.md) fights follow a cover request until the hold begins and list shots, 8,952 requests in 130 missions, without a sighting or the end of a hold. They were not used.

### What the place offered when a blind hold ended

`read_holds.py` over the 88 new fights. For every hold the dry run measures the soldier's spot toward the place he holds for an enemy: the threat of the hold, or the enemy a squadmate saw last when that is another and under 10 s old. Rays go to six heights at 21 spots across the line to that place, and to 36 spots on rings of 3, 6 and 9 m. The choices are those of the plan, and a hold is counted under the first that applies.

Holds with no view by the observer's test that ended as "threat lost":

| Toward the place he holds for the enemy | VR broken ground, 373 | VR village, 195 | Altis village, 491 |
| --- | --- | --- | --- |
| He has a view of it as he is | 4% | 2% | 6% |
| A rise gives the view | 27% | 20% | 1% |
| A step to an edge within 2.5 m | 20% | 18% | 3% |
| An unseen way to a view within 9 m | 36% | 37% | 16% |
| A short rush only: a view within 6 m, shown on the way | 0% | 1% | 2% |
| None of these | 13% | 22% | 56% |
| He holds no place for the enemy | 0% | 0% | 16% |

Every blind hold that ended other than by death or the end of the fight, 751, 506 and 1,500 holds: a rise 24%, 21% and 1%, an edge 28%, 20% and 5%, an unseen way 33%, 36% and 21%, none or no place 10%, 20% and 62%.

- **"He has a view of it as he is"** means the place is in plain view and the enemy is not seen there. The place is stale, or it is above him: the mod's anchor is never lower than 1.5 m above the ground, and a kneeling man's head is at 1.05 m.
- **Toward the true place the counts are lower.** For the same 373, 195 and 491 holds "none of these" is 30%, 32% and 78%, and a rise helps in 16%, 19% and 1%. On broken ground two rises in five that would show the place would not show the man. The true place was read for this comparison alone.
- **The rings undercount on purpose.** A spot counts only when a straight line leads to it. A way round the corner of his own cover is "blocked". The share "none of these" in a village is therefore an upper bound.

**What his squad knew at that moment** (the same holds):

| | VR broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| A squadmate saw an enemy himself within 3 s, 10 s | 90%, 93% | 88%, 94% | 74%, 85% |
| Another squad of his side within 10 s | 97% | 97% | 98% |
| For the enemy a squadmate saw within 10 s: his own place for him is within 5 m of the truth | 94% | 89% | 69% |
| The mod's anchor takes that place | 92% | 93% | 75% |
| Where only another squad saw an enemy: his group knows that enemy | 17 of 17 | 11 of 11 | 23 of 72 |
| His own sight time is under 30 s old (today's rule for a rise may still weigh it) | 89% | 92% | 69% |
| It is older or absent, and a squadmate saw an enemy within 10 s | 8% | 7% | 22% |

On the VR maps every squad sees the same enemies, so the other squad's enemy is known anyway. On Altis the soldier's group knows it in a third of the cases and his place for it is a median of 494 m off, which is the engine's filler for an unknown target.

**What came next** in the new fights matches the held ones: 74% to 88% walked over 3 m. A view within 10 s came to 66% and 62% on the VR maps and to 20% on Altis, a hit to 8%, 12% and 3%. Where the place had offered a view from there, an edge or an unseen way, 30% on Altis got a view in those 10 s, against 16% where it had not.

**The two meanings of blind, on the same holds.** Of 1,351 ended holds on broken ground the observer finds no view in 751 and his own knowledge no sighting in 388. For the village it is 506 and 259 of 731, for Altis 1,500 and 684 of 1,980. Nearly every hold his own knowledge calls blind the observer does too (362 of 388, 250 of 259, 676 of 684). The gap is the heard shot and enemies beyond the observer's three.

**Not measured.** The dry run did not trace which gate of today's rules refused a rise that the place offered. On the VR maps the place offered one in a fifth to a quarter of these holds and the soldier's own sight time was young enough in nine of ten, yet he stood up in 2%. The trace of the Fight From Cover pilots names the likely gates: the rest after a task, heavy fire, the wait for the next maintenance pass, and no second look on the same sighting.

### What a squad knows

`read_knowledge.py`. A field: the enemy stands 40 m north of the spotter S1, whose screen is taken away at 0 s and put back at 40 s. M1 (10 m west) and M2 (150 m west) are in his squad. N1 and N2 are another squad 30 m east, F1 a third 300 m east, V1 a fourth 1000 m east. All but the spotter stay behind walls 3.7 m high. At 60 s the enemy is set down 20 m to the east, unseen. Times are medians over 3 missions, server only, and did not differ between the mod and plain Arma by more than 0.1 s.

| What he holds of the enemy, seconds after the spotter's line opens | S1 | M1, M2 | N1, N2, F1, V1 |
| --- | --- | --- | --- |
| In `targets [true, 0]`, with a place | 1.4 | 1.4 | never |
| Sight time in `targetKnowledge` | 1.4 | never | never |
| Group flag, `knowsAbout` of the soldier 4 | 3.0 | 3.0 | never, 0 |
| Unit flag, entry in `nearTargets` | 3.0 | 6.4 | never |
| Danger time | 6.4 | never | never |
| `knowsAbout` of his side above 0 | 6.8, or 5.1 when the spotter leads | the same | the same |
| Place off the truth, at 39 s and 59 s | 0.1 m | 0.1 m | none held |
| Place off the truth at 89 s, 29 s after the enemy was moved 20 m | 20 m | 20 m | none held |
| Error figure | 0.07, then 0.02 | the same | 1000 |

- **Radios and distance made no difference** within the squad: M2 at 150 m without a radio reads as M1 at 10 m.
- **Who leads** changes one thing: the side's `knowsAbout` rises 1.7 s sooner when the spotter is the leader.
- **When the spotter fires** (90 rounds from 3.9 s), his squadmates' unit flag comes 0.1 s after the group flag instead of 3.4 s. The other squads, 30 m from the muzzle, still get nothing.
- **When the enemy fires** at the spotter (about 100 rounds from 0.5 s to 47 s): M1, 10 m from the man shot at, holds a sight time from the first shot and it stays under 0.1 s old while the fire lasts, with no line to the enemy at any sample. M2 at 150 m never gets one. N1 and N2 get a sight time from the first shot too, their group flag about 3 s later, an error figure of 55 and a place 37 to 58 m off that does not improve. F1 and V1 get nothing. The scene cannot tell hearing from rounds passing near.
- **The sight time outlives the line.** In 28 quiet fields on a server alone it was last renewed 4.6 to 5.0 s after the screen came back, and 3.1 to 4.0 s where a client was connected and the server owned the spotter. Where the client owned him it stopped within 0.2 s in 5 of 24 fields and after 3.0 to 5.1 s in the others.
- **`targets [false, 0]` lists every soldier of the scene from the start,** known or not, and `targetKnowledge` of an unknown soldier returns a place hundreds of metres away with the error figure 1000. Read the place only behind a flag.
- **`getHideFrom` and `nearTargets`** return the same place as `targetKnowledge`, with a height above the ground where `targetKnowledge` gives it above sea level (1.22 against 6.22 on ground at 5 m).

**Ageing over 420 s** (one mission of four fields with the mod and one without). The group flag, the unit flag, `knowsAbout` of the soldier and the `nearTargets` entry went together, for the spotter and both squadmates in the same sample, at 404.2 s in all four fields with the mod and at 404.4 s in all four without. That is 360 s after the spotter's sight time was last renewed. Until then `knowsAbout` read 4.00 throughout. Afterwards the enemy is still in `targets [true, 0]`, `targetKnowledge` still returns the old place, 20 m off, with the error figure 0.018, and the side's `knowsAbout` is still above 0.

**On another machine** (2 missions a configuration, a Headless Client that owns either the spotter's squad or the squad of N1 and N2; the client's clock was 0.06 to 0.08 s behind the server's, 0.22 s in one mission). The owner's reading has the same steps in the same order whether the owner is the server or the client: the flags 1.6 s after the first sight, a squadmate's unit flag 2.6 to 3.0 s after that. The other machine's reading of the same soldier is a different record: flags 0.3 to 1.9 s later, the squadmate's unit flag 2.6 to 3.4 s later, no danger time ever, and a place that is 0.1 m off the enemy 29 s after he was moved, where the owner's is 20 m off. The side's `knowsAbout` also rises at different times on the two machines.

### Kinds of place

**The rules** are in `read_places.py`. A man's spot is hidden when the threat point sees none of four heights from 0.3 to 1.05 m there. An **edge to fight from** is a free spot from which a kneeling eye sees the point and where the whole kneeling body shows there or 0.25 m further out, with three hidden spots in a row beside it. That is "room to come out" and "room to be hidden" for one threat. An **end of his cover** asks the walls alone: three spots in a row with something that stops a round within 4 m ahead, and beside them a free spot with nothing within 12 m or nothing nearer than 2 m behind that wall.

**The lanes agree with what was built.** A container corner, a house corner, a stone house corner, the end of a tall wall and the end of a stone wall read as an edge 0.5 m from the soldier with a corner of 90 degrees. The middle of a tall wall, a wall segment narrower than a man and a wooden pole read as no edge. A corner with a crate where he would come out reads as no edge on that side. Sandbags, a concrete barrier and a low rock read as a low top he looks over kneeling, an earth barrier as one he would stand for, with its ends found. A car is seen under, and its end is not an edge by this rule, because a lying body shows beneath it.

**Places in fights**, at 1.5 s into each hold, toward the place the soldier holds for the threat of the hold. All 88 fights:

| | VR broken ground, 1,469 holds | VR village, 791 | Altis village, 2,138 |
| --- | --- | --- | --- |
| Range to the place, median | 191 m | 156 m | 121 m |
| His spot: hidden standing too | 56% | 61% | 82% |
| His spot: hidden kneeling, a standing eye sees | 25% | 31% | 5% |
| His spot: hips hidden, a kneeling eye sees | 15% | 3% | 6% |
| His spot: open, or hidden in part | 4% | 5% | 7% |
| Something that stops a round within 4 m ahead | 92% | 93% | 77% |
| An edge to fight from within 2.5 m | 716 (49%) | 414 (52%) | 240 (11%) |
| He would come out to his left, right, either | 259, 343, 114 | 191, 147, 76 | 111, 92, 37 |
| From where he stopped to where he would kneel: 0 m, to 0.5 m, to 1 m, to 1.5 m, to 2 m | 8%, 37%, 26%, 18%, 11% | 9%, 39%, 29%, 14%, 9% | 9%, 25%, 25%, 25%, 15% |
| A kneeling muzzle has a clear line from the edge | 98% | 99% | 89% |
| The same edge count toward the enemy's true place | 40% | 47% | 7% |

The second grid added the wall profile, 709, 415 and 1,021 holds:

| | VR broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| Hidden kneeling | 82% | 93% | 86% |
| Of those, his cover ends within 2.5 m | 81% | 85% | 56% |
| From where he stopped to where he would kneel, median | 0.75 m | 0.75 m | 0.5 m |
| It ends to his left, right, both | 173, 203, 92 | 154, 109, 65 | 156, 153, 187 |
| The wall he would kneel behind is ahead of him by, median | 1.7 m | 1.6 m | 1.5 m |
| The threat's place shows from such an end | 66% | 57% | 16% |
| One kind a hold: edge that shows the place | 49% | 50% | 10% |
| End of his cover, the place stays hidden | 22% | 34% | 41% |
| Low top | 16% | 6% | 8% |
| Middle of something tall | 11% | 10% | 37% |
| Open or hidden in part | 1% | 0% | 5% |

- **Why the Altis village differs.** Of the holds there with something within 4 m ahead, that thing is all that screens the threat's place in 16%. In 84% something further off screens it too: another house, or the enemy's own cover. On the VR maps it is 40% and 43%.
- **The object.** On Altis what hides him, where his spot is not open, is a wall or fence in 1,089 of 2,025 holds, a house in 391, a vehicle or wreck in 192, another object in 134, a container in 54, a bush in 42, a tree in 28, and nothing within 60 m in 63. An end of his cover belongs to a wall or fence in 255 of 496, a vehicle or wreck in 77, a house in 61, a bush in 33. On the VR maps nearly everything is a placed wall or barrier.
- **The corner.** The faces could be measured at 392, 138 and 129 edges. The others end a top that steps down before the cover ends, and the rays were cast at the step. A second face stands round the edge at 97%, 93% and 84%. Its angle to the face he hides behind is 70 to 110 degrees at 312 of 382, 91 of 128 and 100 of 109, with a median of 90. On Altis the second face goes 1.5 m deep or more at 62 of 109, a building or a thick wall. On the VR maps it is 0.4 m or less at 316 of 382 and 105 of 128, the end of a thin wall.
- **Perceived against true.** The kind of his own spot is the same toward both in 84%, 93% and 88% of holds. An edge by the perceived place is also one by the true place in 551 of 716, 360 of 414 and 121 of 240, nearly always on the same side.
- **The two grids agree.** Edge share 48% and 49% on broken ground, 55% and 50% in the VR village, 13% and 10% on Altis.

**The ray normal.** Rays from eight sides at two heights, against the direction of the face worked out from a second hit 0.15 m and 0.5 m to the side.

| Object | Rays | Mean error at 0.15 m | At 0.5 m | Over 10 degrees at 0.15 m |
| --- | --- | --- | --- | --- |
| Placed houses and containers (VR) | 144 | 0 to 0.1 | 0 | 0 |
| Placed walls and barriers (VR) | 109 | 1.3 | 1.8 | 4 |
| Placed rocks (VR) | 40 | 3.5 | 15.8 | 5 |
| Altis houses | 74 | 3.9 | 10.4 | 5 |
| Altis walls | 57 | 6.2 | 5.6 | 8 |
| Altis fences | 53 | 23.0 | 1.9 | 13 |
| Altis rocks | 68 | 7.7 | 15.3 | 5 |
| Altis trees | 12 | 14.5 | 57.0 | 6 |
| Altis bushes | 40 | 11.2 | 13.1 | 6 |

Every normal has length 1 and all but 1 of 625 face the ray. On a house wall the normal is the wall's. On a rock it is the facet's, good for the spot that was hit and not for the rock. A fence returns its slats close up. A ray that starts inside an object returns distance 0 and a normal that points down: treat that as "inside". Map objects have an empty class name, and the model name and the map's kind identify them.

## Implications

- **The blind hold is the common hold, and its end is a hand-back, not a decision.** Three quarters of the men sent back walk a few metres, and a quarter of those are back at the same place within 20 s. That is the measured cost of ending the hold on his own clocks while his squad still sees the enemy.
- **A squadmate's report is good enough to act on and today's rules cannot date it.** The place is exact and arrives at once. What is missing is its age: the report never gives him a sight time, the error figure never grows, and the place does not move when the enemy does. A rule that wants "the squad saw him within 10 s" has to read the squadmates' own sight times. Whether it may is a decision for the maintainer.
- **The sight time is not a sighting.** It is renewed for 3 to 5 s after the line is lost and by every heard shot within about 50 m. Today's "threat lost" rule and the 30 s memory of the rise both read it. A hold therefore lasts while the enemy keeps firing nearby, and a rise can be weighed for an enemy he has only heard, provided his squad gave him an exact place.
- **Another squad's knowledge does not reach him.** Any use of it would have to be built, and would be a squad-to-squad channel the engine does not have.
- **The corner routine has two different sizes.** By the test of the sketch, hidden room and room to come out toward one threat, it applies to half the holds on the VR maps and one in ten in a real village. By the walls alone it applies to half the holds in the village too. The difference is whether the routine is for seeing a known place or for watching from the end of his cover.
- **Seating is a short step.** Where an edge exists the soldier stopped within 1 m of the place to kneel in 59% to 77% of cases and within 0.5 m in 34% to 48%.
- **The rise is a low-wall behaviour.** It is the first choice on ground with barriers and absent in a village, where 82% of holds are behind something taller than a standing man.
- **Evidence still missing:** the gates that refuse today's rise, a view of the man as against a view of his place, ways round a corner, and any price for the choices. The dry run cannot give these. A prototype with a trace can.

The [draft plan](../plans/blind_hold_return.md) says what follows for the choice at the end of a blind hold.
