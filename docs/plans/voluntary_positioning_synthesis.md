# Unified voluntary positioning

[Moving between positions](../decision_roadmap.md#moving-between-positions) · [Merged, released in v1.29](#integration-on-master), 22 December 2026 · `codex/voluntary_positioning_synthesis` at `9c64f6f`, gameplay `a08a80d`

## Design before integration

Evaluate the combined movement and cover build at `3266f6e` against a single default-on choice for free and held AI. Preserve its emergency and player paths and existing task owners. Keep [Kestrel's comparison](voluntary_positioning_kestrel.md) at `89bf391`. Adapt the stationary-anchor correction and outdoor route check from Claude `89bc2a7`, and the already-visible danger observation and wall samples from Gemini `a67bf7b`. The three candidates share the same parent. Do not stack their movement or fire controllers.

A soldier can keep a working angle, recover, look, volunteer fire or suppression, continue travel, seek a firing position, pursue an observed loss or resume duty. A projected firing lane cannot authorise a shot. Distinguish observed and predicted protection. Prefer useful protected openings at either end of a wall, account for a short landing and charge travel and exposure independently of the configured radius. Carry the original duty and deadline across voluntary trips. Do not let a change in assignment alone rearm the last trip. Yield to a new order, player, locality change or lock even at a failed hop or landing. Keep native engagement available.

Run the existing movement, long wall, short fence, duty and fire controls. Check new cases for exposure, a returned focus and interrupted travel. Compare against the exact parent with matching control fixtures. Run HEMTT, self-test, full dedicated and HC suite, plus separate teamfight comparisons on fixed harness `bcfa7f0`. Preserve counterexamples including lost sight after seemingly successful travel, excessive exposed fire and route errors. No human acceptance, master integration or release.

## What to play

Use the default settings with CBA and one copy of bCombat. This branch includes [the fluidity and successive cover build](fluidity_cover_playtest.md). It does not change the release version. Compare with that exact parent if a soldier seems excessively active or stationary.

1. Start a waypointless AI squad in sight of opponents. Lose sight behind a tall wall with a low firing position 25–35 m along it. Include a nearer option that requires crossing exposed ground. Compare an existing hold and a soldier who settled without a cover order. Watch where the soldier actually plants their feet, who sees whom first, where the muzzle points and how much torso is shown.
2. Repeat behind a short fence and at a working protected angle. Can the soldier fire from there without leaving? Close the new angle. A later personal sighting can support another move. Watch for two empty trips, aimless reversals or a prolonged straight running animation.
3. Repeat in YELLOW and RED with return fire and damage. Try the end of a wall with nothing protecting the far side, then several squads with mixed fields of fire. Watch for casualties during a dash or a rise, missed pursuit, and useful fire lost when a soldier moves on.
4. Edit a squad MOVE, command a personal Move or Stop, or take over in Zeus partway through a leg. Watch the next actual turn, stance, later speed and regroup. Also try a player-led squad, JIP and a transfer to an HC. The new long movements belong only to AI-led groups.
5. Disable Initiative in Lulls, then separately disable Halt Cover. The former removes volunteer trips and the latter removes the free start. Contact Cover remains opt-in. Vary the outdoor and building radii independently. Debug level 30 logs position offers, selected action and admission. Follow the cover owner log to distinguish admission, command, travel and arrival.

## Selection and limits

The [earlier comparison](voluntary_positioning_kestrel.md) is the starting implementation and a historical evidence record. The changes here supersede its travel safeguards and weights. The primary comparison uses the same YELLOW and RED valuation and leaves the engine's attack and mission permissions intact. Halt and optional Contact offer local candidates. Initiative contributes firing, recovery, posture and travel. An observed loss can justify pursuit. Resume can compete on discretionary release. Emergency reactions, required returns, the parent's formation refresh and player Halt still have separate responsibilities. No squad orders are issued. The existing unstuck fallback now runs without a nearest enemy, so check for missed recovery during combat.

* A visible danger cue can retain a personal observation between sweeps. A forecast uses terrain and the perceived point. No hidden target is read to predict a lane. First issue spends that observation for movement, including across a switch of focus and back. Local memory retains use times for other recent targets, not a list of their positions. Continued travel inherits the original duty and a hold retains its cap. Trip count alone has no default ceiling.
* The search uses the configured radii, a fixed origin for voluntary trips, the existing smaller area on an active route, bounded object and building samples and up to ten qualifying routes. Changing radius changes candidates. It does not make any particular exposed metre cheaper. A clear straight trip can use the existing guarded stride up to 40 m. There is no chain of forced strides around obstacles.
* Score the remaining part of a 24 s opportunity. Charge exposure at 1.2 plus 0.015 times suppression per metre on position and shelter proposals. An opening loses additional value for each projected torso point left unscreened, more under pressure. Short initiative steps also pay for open ground. The firing pose matters even when the destination itself is safe while crouching. Long wall samples include the centre and protected ends. Short dashes check a 0.4 m early stop, longer travel 0.9 m. The projected line is an estimate. The existing fire executor remains responsible for engagement.
* The first pilot at 16144d3 added extra samples even to compact barriers. All four shortcut actors chose the exposed side and all four sheltered arrivals saw but recorded no hits. In a small joint revision I limited extra samples to long geometry, increased the crossing charge and checked movement ownership again before a hop could hand off. The experiment does not isolate their separate effects.
* Outdoor travel beyond 10 m can end if a native path goes over 5 m off the priced segment after 1.5 s. A genuine detour around a barrier can also trip this check. Buildings are exempt. A new order, lost claim or changed ownership may end a move before a landing. A landing earns a prompt opportunity to look, without a forced five-second standing interval or invented sight renewal.
* Claude's route and return safeguards transfer well. Its independent review before pursuit and Halt would leave two decision paths. Gemini's retained observations and wall samples are useful. Its heavy search, repeated hop chain and favourable opposed trial need caution. The fixture primes a candidate-specific observation path and the ordinary costs and exposure were high. Use the independent trials below for this build.

## Verification

Gameplay pin `a08a80d1ce138a89e424f412273e8eddea88dc52`, PBO SHA-256 `acec57a4740f008ce5b4b65f9024b64cb3d8858bffd9c2a988a5ca6e26d45cba`. Parent `3266f6e`, PBO `4ffeca520a40f50da554319f332d176fd6e591e4b5cc9e22e5ab7650518752c5`. Use the synthesis fixtures on both builds. These are observations from the dedicated server. No human playtest, integration or release decision.

### Matched scenes

The pilot used `ab1-a2aceb679571`. For the revised build run the following from this branch. The second arm of the control uses the same parent. Keep the scenario filters, worker counts and repeat numbers when comparing fixture identity.

```sh
scenes=wall_yellow,wall_red,fence_yellow,fence_red,wall_limited,opposed_yellow,opposed_red,stride_pause
python3 tools/run_tests.py ab --base 3266f6e --head 3266f6e -k bench_successive_cover,bench_lull,bench_stride --scenario "$scenes" --repeat 1 -j 7
python3 tools/run_tests.py ab --base 3266f6e --head a08a80d -k bench_successive_cover,bench_lull,bench_stride --scenario "$scenes" --repeat 2 -j 8
python3 tools/analyze_benchmarks.py .hemttout/test/ab/ab1-ed579c68827c --noise .hemttout/test/ab/ab1-52f7e3f321e3 --baseline 3266f6e --report tmp/synthesis/final_review.md
python3 tools/run_tests.py ab --base 3266f6e --head a08a80d -k bench_successive_cover --scenario fence_red,fence_yellow --repeat 3 -j 6
python3 tools/run_tests.py ab --base 3266f6e --head a08a80d -k bench_successive_cover --scenario fence_red --repeat 3 -j 6
```

The [analyzer](../../tools/benchmark_analysis.md) found 318/318 comparable metrics with compatible same-build evidence. The control is a single repeat. Several assignments share a mission. Use these as examples of behaviour and sensitivity. Deaths and scenario averages do not establish population effects.

| Observation | Parent | Synthesis |
| --- | ---: | ---: |
| Long wall, fresh sight after screening, shelter / shortcut / free | 0/12 | 11/12 |
| Same actors hitting with personal view, in hold, at least two torso rays blocked | 0/12 | 5/12 |
| Short fence, first sight recovery in the mixed run, single / second / short | 11/12 | 4/12 |
| Same short cases, initial sight confirmed before the wall | 12/12 | 5/12 |
| Short scenes run first in a new mission, sight recovery | 17/18 | 18/18 |
| Same fresh short scenes, at least one screened hit in hold with personal view | 1/18 | 7/18 |
| Edited, personal and route plans recorded in the main wall and fence cases | 20/20 | 20/20 |

In the mixed run, seven of eight short misses on the synthesis lacked initial personal sight and never searched. Preserve those failures. To separate this from travel quality, take YELLOW first from `ab1-31eee2f051d9` and RED first from `ab1-14fccc5ac384`. Each had nine starters who saw the opponent before the wall, on both arms. The RED scenes running second in the former comparison had seven of nine initial sightings on each build and one versus seven recoveries. Scene order matters. The source of the inconsistent initial sight remains open.

In the main comparison three of four shortcut actors aimed about 31 m along the sheltered side, the fourth did not take a trip. The reduced-radius wall prevented all six far arrivals. Four regained sight via short trips but none recorded a screened hit. A working control made a short tagged Halt in one of eight ordinary lanes. All eight stride trials per arm reported the new east plan. The four-moving fraction averaged 0.235 on both builds while the slowest northward gain fell from 51.6 to 44.2 m.

In the opposed 4v4 scenes 64 soldiers per arm produced 0 versus 17 position choices. All 17 issued, 15 bodies departed over 1.5 m, nine reached a hold, seven saw near the goal and three recorded sight there in a screened hold. Five lost the opening or duty, three yielded to fire. The largest recorded live search took about 3 ms. Both sides pooled, YELLOW idle fraction rose from .448 to .499 while exposure fell from .555 to .472. RED idle fell from .421 to .386 while exposure rose from .534 to .626. The same-build changes were substantial. Survival was 45/64 versus 47/64.

### Independent challenges

* Claude's wall fixture from `89bc2a7`, adapted to observe this branch's admission and travel with the Q7-specific switch lanes excluded. Two fresh pairs per colour in `ab1-292d4b1dca52` and `ab1-ae9f1ef0551f`, with parent controls `ab1-91873770aabd` and `ab1-72ee074afa8f`. All four simultaneous shortcut choices preferred the sheltered side, all four saw and fired, three hit versus none. All four closing cases landed twice but none fired near a landing. All four blind open-edge soldiers hit versus one, at 77% versus 8% observed exposure. No tagged trip in the working or lost cases.
* The two actual mid-trip edits ended the bCombat move within 0.07 s. Both plans pointed at the new goal within 0.27 s and all 168 samples after five seconds still showed the correct MOVE. Both bodies nevertheless went south and ended farther from the goal. Four of eight parent control edits also ended farther away. This remains a practical delay with no evidence here of an overwritten command.
* Kept the teamfight harness separate at `bcfa7f0`. Run `bench_teamfight` on the two pinned builds with `--scenario waypointless_shift_24v24_w,waypointless_shift_24v24_e,broken_ground_24v24_w,broken_ground_24v24_e --fresh-missions --randomize-order --order-seed 20261222 --repeat 1 -j 4`. Eight healthy missions, one pair per orientation, `ab1-03205553c9d7`. The parent control `ab1-b05078cfdd10` covers the waypointless scenes only. There were no position requests on broken ground. Both focal attacks advanced farther, with less protected sight and more laggards. Attribution is uncertain.
* All 15 candidate requests in the 24v24 panel occurred in waypointless fights. Eight of twelve open edges and one of three low barriers reached holding. Each of those nine had sampled personal sight and a burst in the following six seconds, stopping at release, departure, death or a new request. Only four of 19 bursts had at least two screened torso points at the preceding sample. Only two also showed personal sight at that sample. All four linked enemy impacts had no sampled screening. These timings cannot establish exact pose at impact. Inspect the candidate west soldier 2 at 68–80 s and east soldier 9 at 14–19 s.

This warrants a playtest of the longer search and return to combat. The largest remaining risk is paying for sight with the entire body. Check that and unproductive second trips before increasing eagerness again. Human checks remain for posture and animation, damage, clutter, pursuit, route pace, radio, player and Zeus orders and multiplayer transfers.

### Automated checks and remaining uncertainty

HEMTT check, build and harness self-test passed. The initial synthesis passed two copies of eleven focused tests. On the final gameplay pin, six-shard HC run `6150c000` and eight-shard confirmation `9ed1b434` each recorded 86/87, zero skipped, zero harness script diagnostics and passing HC locality. The first runner exited early with status 143. All six servers remained up and completed. Their retained RPTs were checked with the harness parser. The confirmation ran normally.

The first failure was a personal sighting by the screened squadmate in `test_perception`. The second was the absent native engagement prerequisite in `test_attack_codex`, which disables initiative, Halt and direct hops. Both failures have [earlier examples](movement_fluidity.md). Both tests passed 3/3 separately on each build, including parent controls from a clean archive. Neither full run passed outright. Attribution remains open.

The two interactive replays, raw tallies, analyzer reports, challenge snapshot, handoff bundles and test logs are local artifacts under `tmp/synthesis/` in the playtest worktree, with the separate teamfight run in the detached field checkout. All 132 Claude and 433 Kestrel evidence files and all 56 Gemini payload files matched their lists. The Gemini ZIP itself matched the supplied SHA-256. Its checksum list also tries to hash itself and that one entry differs.

## Integration on master

**22 December 2026 · merged, unreleased.** The maintainer played this build in Zeus, then asked for it combined with [long strides](long_strides.md#integration-on-master). The combined build at `0f287bd` played well and both changes were accepted. Merge `8b239cc` brought it into master with the [movement](movement_fluidity.md) and [successive cover](successive_cover.md) experiments and [Kestrel's comparison](voluntary_positioning_kestrel.md) that this build already contained. v1.28 remains the last release.

**What the Zeus sessions could show.** A squad given a Zeus Move has an active waypoint and a MOVE command, so its soldiers were never offered a free trip. They could still move between holds. A squad left alone was eligible once halted with a fresh personal sighting. No build offers a bound forward under a live route. This is read from the gates and not confirmed inside Zeus.

**Checks.** The full suite with a Headless Client passed on the combined build, 89 of 89 with no script errors and locality passing. The two tests that each failed once on this branch alone passed there. The mixed short-fence result, exposure at a bare wall end and the lost ground after a mid-trip edit recorded above are unchanged by the merge and remain open.

**Still open.** In ten 24v24 assaults this build spent more time in prolonged stops than v1.25, mostly soldiers standing on a live route without a task. Neither accepted change addresses that. See the [coordinator's recount](../workpad/positioning_playtest.md#recount-by-how-far-the-fight-had-got).
