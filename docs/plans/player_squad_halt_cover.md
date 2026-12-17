# Halt Cover for Player Squads

[Compatibility issue before release](../decision_roadmap.md#p4a) · 17 December 2026 · Base `099b550` · `codex/player_squad_halt_cover`

## Scope

The [settings review](../workpad/settings_1_26.md#findings-for-players-and-mission-makers) still applies. [Maintenance](../../addons/main/lib/maintenance.sqf) checks `isPlayer` directly and only calls [Halt](../../addons/main/lib/halt.sqf) for AI leaders. The existing test substitutes `is_player_led` and calls Halt directly. Its AI stand-in would also bypass the exclusion in an ordinary sweep, so a cover move alone cannot detect the bug.

Route player-led AI in COMBAT through the same leadership predicate as Halt. Only offer Halt when opted in, after routine cleanup and outside a tick that just handed movement back. Keep the AI-led sequence intact. Preserve the existing player settle time, perceived threat, order and formation checks, cover switches, leash and destination choice. Leave scoring, reactive cover and the waypoint convention alone.

Halt still submits an initiative-priority cover task. [Launch and release](../command_ownership.md) stay with the existing task and owner. A reaction can preempt, a replacement order takes precedence, and the halt epoch ends the hold when the player departs. Add no commands or retained state.

## Verification plan

Exercise the full sweep with the player option off and on, check for calls into AI-only actions, keep personal orders and movement locks, and check a real move, hold, release and replacement. Compare ordinary AI squads and player stand-ins with and without the option. Run the build, harness self-test, focused repeats, full HC suite and analyzed master comparison.

**Human checks still needed** — Lead local AI in COMBAT near cover with a known enemy. With the default off, wait without incoming fire. Turn the option on and wait roughly ten seconds plus maintenance ticks. Check a short shift and then walk beyond three metres. Repeat with Stop, Move and Return to Formation before and during cover. Check other squads and try hosted multiplayer with a remote leader.
