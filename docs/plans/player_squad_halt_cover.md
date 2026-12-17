# Halt Cover for Player Squads

[Halt decisions](../decision_roadmap.md#p4a) · 17 December 2026 · Base `099b550` · `codex/player_squad_halt_cover`

**Released in v1.27.** The maintainer reported a successful playtest and approved the merge and release on 17 December 2026. Branch tip `68d16a3` merged as `aa39762`. Gameplay matches the playtest at `f17affb`. Later branch commits corrected the follow benchmark and recorded evidence.

## Scope

At `099b550` the [settings review](../workpad/settings_1_26.md#findings-for-players-and-mission-makers) still applied. [Maintenance](../../addons/main/lib/maintenance.sqf) checked `isPlayer` directly and only called [Halt](../../addons/main/lib/halt.sqf) for AI leaders. The old test substituted `is_player_led` and called Halt directly. Its AI stand-in also bypasses the old exclusion in a sweep, so a cover move alone cannot detect the bug.

At `f17affb`, maintenance uses the same leadership predicate as Halt. For player-led AI in COMBAT it can offer Halt alone, after routine cleanup and outside a tick that just handed movement back. The option defaults off. The existing checks for a local leader, settled group, perceived threat, orders, formation, cover settings and leash still apply. The AI-led sequence, scoring, reactive cover and waypoint convention are unchanged.

Halt still submits an initiative-priority cover task. [Launch and release](../command_ownership.md) stay with the existing task and owner. A reaction can preempt, a replacement order takes precedence, and the halt epoch ends the hold when the player departs. No new commands or retained state.

## Verification and handoff

The [VR test](../../tools/test_harness/bcombat_test.VR/tests/test_halt_player_squad.sqf) substitutes the leadership predicate, traps AI-only calls during a controlled sweep and runs the real cover task. The old PBO failed the isolation check, reaching five AI-only calls in a sweep. The first patched batch passed 9/10. One replacement case lacked a pending move after two holds. Waiting for leader and member to settle together and refreshing the enemy observation gave 10/10. Final `--no-build -k halt_player_squad --repeat 10 --timeout 500` passed 10/10 (`36d9d0cc`), including the completed hold, departure, option disable, replacement before launch, reservation cleanup, active Move and Stop.

HEMTT check, build with `--no-bin` and harness self-test passed. `python3 tools/run_tests.py --hc -j auto` passed 72/73 in `30812c7f`. Both direct and suppressive checks failed for the 0.35 m off-axis ally at 25 m in `test_lof_safety`. Both line-of-fire tests passed 3/3 focused repeats (`c265389b`). The unchanged full rerun passed **73/73** (`5d80fb40`). Cause unresolved. Both full runs passed HC locality with no skips or harness script diagnostics. Raw Linux logs include the allowlisted pre-mission `a3_characters_f` notice.

### [Halt comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf)

One repeat each of `python3 tools/run_tests.py ab --base master --head .` (`ab1-6f040c46d703`) and `--base master --head master -k halt_cover` (`ab1-19c0f5f57e7e`). Clean `f17affb` supplied both missions. The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) accepted both runs with no exclusions, 510 rows per side across 137 scenarios and 16 per side in the control. Mounted mod digests began `6c4c89d2b619` for master and `4a1450236337` for the patch. Tested PBO SHA-256 `10198c274cc9c5a5008fda40c0efb17725b65f486a3b963f2325ce120ef124da`.

- Four groups of three AI subordinates per setting, passive opponents, scripted leader departure. All 12 subordinates per setting reached AI-only combat maintenance on master, **zero** on the patch. Both builds recorded zero Halt holds with the option off and 12 with it on. In each build all 12 were exposed at the end of the halt with it off and none with it on. No final movement claims. Both AI-led scenarios also ended the halt with nobody exposed on either build.
- **Discard the original follow times.** With the option on, `tFollow` returned values for 4/4 groups on master and 2/4 on the patch, against 3/4 and 4/4 in the control. Trial index 3 always reported 0–0.1 s to move 3 m, even in the control. The [index check below](#checking-actual-movement) explains why. Leader travel also varied, averaging 13.8 vs 8.95 m and 21.93 vs 15.03 m in the control.
- Live results elsewhere were mixed. Normal advance gained 13.35 m per soldier but lost 23.85 m with damage enabled (two trials each). No matching control for those fights. This single run cannot establish a gameplay effect there.

### Checking actual movement

The original `tFollow` result above is invalid. In the dedicated-server check `cdd9855b`, `findIf` retained the outer trial's `_forEachIndex` for all three members. Trial 3 therefore looked beyond the three starting positions. At `ae75b14` the [Halt benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf) pairs each soldier with its own position in an inner `forEach`. Even corrected, this measures when all three have displaced at least 3 m. Check direction and arrival separately. The shipped files still match `f17affb` byte for byte.

**Corrected comparison.** HEMTT check and build, the harness self-test and a fresh full HC run (`a8aa6dbe`, 73/73 including locality, no skips or script diagnostics) passed. With `ae75b14` supplying the four Halt scenarios, repeat the commands above using `-k halt_cover` for both. The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) checked the revised comparison `ab1-473bf4d0e76f` against the new same-master control `ab1-e9b2bdc869b8`. All 34 metrics had comparable coverage and matching control data. No exclusions.

The patched player stand-ins again had zero AI-only dispatches, 0 holds off and 12 on, with no outstanding movement claims. With the option on, all three members displaced 3 m within the 15 s window in 4/4 groups on the patch and 3/4 on master. Mean times among successes were 12.68 and 10.80 s respectively. The same-build control gave 4/4 on each side at 10.10 and 11.23 s. With the option off, no group met that criterion on either build in either run. Small samples, different leader travel and a moving formation make this unsuitable for ranking rejoin speed.

### Coordinator's player-squad rehearsal

The optional single-player Eden scene uses the actual player, reads the settings and creates a quiet contact near one wall. On dedicated servers the rehearsal substituted the player-leadership predicate, disabled distance degradation and used a local AI leader. With the option off no Halt was recorded. With it on the member moved 4.65 m, held and released on a 5 m leader shift (`79f32a27`).

- In three new holds per order (`cdd9855b`), all three members came within 3 m of a new 18 m personal Move within 16 s. All three radio Stops held after the leader shifted. The two holds reached in three more trials released on a 5 m leader teleport but neither member made 3 m of progress towards the projected slot within 16 s.
- In nine further trials (`e863d6e0`), four did not start a Halt before cutoff. With the leader teleported 5 or 18 m, all three observed holds released and received formation plans. Those members displaced more than 3 m but gained less than 1.5 m towards the projected slot over 34 s. With the leader actually walking away, two of three trials reached a hold. Both members released, followed and ended within 3 m of the engine's final formation destination. The projection used the member's initial position translated by the requested leader displacement. The formation slot can change.
- The small sample and artificial leader prevent a general conclusion about following a human. In play, watch both the end of the claim and the next physical movement. The comparison gives no reason to add another follow command.

**Playtest protocol.** The positive report covers the playtest overall. Individual cases and multiplayer coverage were not specified. To repeat, lead local AI in COMBAT near cover with a known enemy. With the default off, wait without incoming fire. Turn the option on and wait roughly ten seconds plus maintenance ticks. Check a short shift and then walk beyond three metres. Repeat with Stop, Move and Return to Formation before and during cover. Check other squads and try hosted multiplayer with a remote leader.
