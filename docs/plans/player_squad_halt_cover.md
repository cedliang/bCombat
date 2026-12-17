# Halt Cover for Player Squads

[Compatibility issue before release](../decision_roadmap.md#p4a) · 17 December 2026 · Base `099b550` · `codex/player_squad_halt_cover`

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
- **Physical follow remains open.** With the option on, `tFollow` returned values for 4/4 groups on master and 2/4 on the patch, against 3/4 and 4/4 in the control. Trial index 3 always reported 0–0.1 s to move 3 m, even in the control. Verify the existing `_forEachIndex` inside `findIf` before trusting that metric. Leader travel also varied, averaging 13.8 vs 8.95 m and 21.93 vs 15.03 m in the control.
- Live results elsewhere were mixed. Normal advance gained 13.35 m per soldier but lost 23.85 m with damage enabled (two trials each). No matching control for those fights. This single run cannot establish a gameplay effect there.

**Human checks still needed** — Lead local AI in COMBAT near cover with a known enemy. With the default off, wait without incoming fire. Turn the option on and wait roughly ten seconds plus maintenance ticks. Check a short shift and then walk beyond three metres. Repeat with Stop, Move and Return to Formation before and during cover. Check other squads and try hosted multiplayer with a remote leader.
