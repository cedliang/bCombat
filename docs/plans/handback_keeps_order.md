# A cover hold's end must not wipe a mission's order

[Ending a run to cover under an engine ATTACK](cover_leg_end.md) · [Command ownership §4.9 and §4.12](../command_ownership.md#412-who-can-take-an-order-that-an-attack-hides) · [Engine facts and probes](../research/late_orders.md#orders-hidden-under-an-attack-24-december) · 24 December 2026 · Base `a5bbf36` (`claude/test_reliability`) · Work `claude/handback_keeps_order` · Delivered for review

## Decision and scope

A soldier holds cover while his squad attacks. His mission sends him somewhere with a `doMove`. When the hold ended, bCombat sent him back to his formation, and the mission's order was gone.

bCombat now looks at what lies under the engine's `ATTACK` before it hands the soldier back, and gives no command over an order that is not its own. When a hold ends, and whom a soldier follows after it, stay as they are. The end of an overwatch pause no longer wipes an order either.

The look has a price: it interrupts the `ATTACK`, and in fights the `ATTACK` often stays away for some seconds. That crossed two of the limits written down beforehand. No measure of rounds, ground or survivors in the fights got worse beyond the control. **Whether that price is right is the maintainer's to decide** ([results](#results-and-handoff)).

## Evidence before implementation

- **Confirmed.** `test_handback_order` on `a5bbf36`: 20 of 20 soldiers in two missions lost the order, by each of five ends of a hold (the cap, the first reassessment's wake-up, the initiative layer, a grenade, a leader far off). Earlier counts from `bench_attack_codex` are in [the cover leg's record](cover_leg_end.md#results-and-handoff).
- **Confirmed.** Nothing betrays such an order while the `ATTACK` stands (81 rounds), and no command was found that lifts bCombat's `STOP` and leaves a `MOVE` alone. Only the interruption shows it.
- **Confirmed.** Plain Arma often loses such an order by itself when the target dies: 54 of 54 rounds with bCombat off. After an interruption he walks at once. So the fix does better than leaving everything alone.

## The change

In `bcombat_fnc_task_rejoin`, just before the release: if a command is about to be given and an engine `ATTACK` is up, interrupt the `ATTACK` and read the command below, as the cleanup of a called-off run does (`bcombat_fnc_attack_covers_order`).

| What lies under the `ATTACK` | Result |
| --- | --- |
| Nothing, or a `STOP` | The ordinary hand-back. The `STOP` is the hold's own |
| `MOVE`, and this cover move gave a `doMove` that no `doStop` followed | The ordinary hand-back |
| Any other `MOVE`, or any other command | No command. The claim is dropped ("order under attack") and he carries out the order |

A mission's `doStop` given under the `ATTACK` cannot be told from the hold's own `STOP` and is still lost. No engine value separates the two.

**Guards.** Those of the existing interruption (`bcombat_fnc_can_interrupt_attack`): an AI-led squad, a followable waypoint, no mission lock, no hold-fire mode, no speed limit from elsewhere. For a hand-back three things read differently. No task has borrowed `TARGET` and `AUTOTARGET`, so they must be free now. The hold's own pause of the attack (`forceSpeed` 0.01) and a fire task's pause are not limits from elsewhere. A grenade nearby does not forbid the interruption: it is the reason to hand him back at once.

**Where a guard refuses, he gets the ordinary hand-back, as before.** Giving no command would keep every order, but it leaves bCombat's `STOP` below the `ATTACK` with nobody to release it. That would strand every such soldier, order or not. In the counted fights the guards refused 3 of 189 hand-backs, all three in a benchmark that plays a player's squad.

**Command and owner.** `task_rejoin` stays the only issuer. The mode is written and restored in one frame while the claim is held. Nothing is left to hand back or to transfer. `ownMove` on the cover record now lives until the next `doStop` or the release of the claim.

**The overwatch pause.** `bcombat_fnc_stop_clear` gave its `doFollow` whatever command the soldier had by then. It took a visible `doMove` too, with no `ATTACK` involved. The pause is a speed cap and never took him out of his formation, so the `doFollow` now goes only to a soldier without a command or already in formation. This needs no interruption.

**Switch.** `bcombat_handback_keeps_order` (script global, on) restores the old hand-back for a comparison. It is not a CBA setting.

### Alternatives

- **Leave the `STOP` and hand back when the `ATTACK` ends.** It would cost the attack nothing. It would lose the order wherever Arma loses it, and squadmates do not follow a leader who holds. Untried. It is the way to go if the price below is judged too high.
- **Ask on arrival as well.** The `doStop` on arrival takes an order given during the run. Not changed: the `ATTACK` would then stay away for 3.6 to 6.4 of the next 10 s, at the start of every hold under one ([§4.12](../command_ownership.md#412-who-can-take-an-order-that-an-attack-hides)).

### A run that times out

A cover `moveTo` that ran out of time under an `ATTACK` used to walk on to the spot bCombat had given up, 23 of 25 times. The hand-back follows in the same frame and now interrupts the `ATTACK`, and that ends it: 0 of 26 came within 6 m of the spot. Asking in the cleanup as well changed nothing more (0 of 34), so the cleanup stays as it is. Rounds in the next 20 s were 21.2 and 21.4.

It is rare. In the counted fights 210 runs ended under an `ATTACK`: 171 arrived and 12 ran out of time, 8 of them on a `moveTo`. An order the mission gave during a run that ends by itself is still taken by the cleanup's `doStop`.

## What was to count as harm

Written on 24 December before any fight was run with the change. Each comparison has the same build against itself beside it, at the same moment. "Beyond the control" means outside the interval that the control pair shows.

| Measure | Harm | Result |
| --- | --- | --- |
| A soldier in `STOP` whom bCombat no longer claims, after a hand-back that interrupted the `ATTACK` | any | none in 178 watched hand-backs |
| Time from the interruption to the return of the `ATTACK`, for a soldier whose target lives | median above 1 s, or more than a third above 4 s | **crossed.** `bench_attack`: median 0.3 s, 24 of 60 later than 4 s or not within 10 s. 24 against 24: 29 of 33 |
| `bench_attack`: rounds fired per attacker, share of time under an `ATTACK`, ground gained | 10% fewer rounds, 0.03 less share or 5 m less ground, beyond the control | **share at the limit**: −0.03, control +0.02. Rounds and ground not |
| `bench_attack`: share of time idle, or with no command | 0.02 more, beyond the control | not over the three scenes (+0.01). `attack_red` alone +0.04, control −0.04 |
| 24 against 24: sustained standing, ground gained, attackers alive | 0.05 more, 20 m less or 0.1 less, beyond the control | not crossed |
| Either suite | a failure that the base does not show at the same moment | one failure in two suites, `test_peek_arrival`. No suite of the base ran at that moment. The base fails the same check by turns ([below](#suites)) |

## Results and handoff

All on Arma 3 2.22.154089, Linux dedicated, 24 December 2026, about 30 fps, no script errors. The test mission holds riflemen's suppressive bursts to 0.2 s (shipped 1.5 s).

### The order

| Check | Old hand-back | With the change |
| --- | --- | --- |
| `test_handback_order`, the six cases with an order | every order lost, one mission | 120 of 120 soldiers walked to the ordered place, ten missions |
| The same test: no order, a player's squad, a waypoint that ties him | the ordinary hand-back | the same, ten missions |
| `bench_attack_codex` with the order at 19 s, inside the hold (`ab1-f929cee28a15`, 32 trials a side) | 14 orders lost, ground towards the order 7 m | 0 lost, 31 m |
| The same as repaired, order at 28 s (`ab1-a89a740aca07`, 32 trials a side) | 0 lost, 19 m | 0 lost, 26 m |

"Lost" is under 5 m of ground. The gain in the last row is time: after an interruption the order shows as soon as it is given. Without one it waits for the target's death.

An earlier state of the test failed twice, both times by its own doing. It laid its pause over a real one, which left the soldier at speed 0. And once a `doMove` ended the `ATTACK` at once, so nothing lay under it. Both are repaired, and each repaired case then ran alone in eight missions without a failure (160 and 156 soldiers).

Deliberate breaks, one mission each. Without the guards the player's squad case fails, with the soldier's own `doMove` taken for an order the `own` case fails, and on the old code the first case fails.

### The price in fights

The build carried a watch: every hand-back under an `ATTACK` that the guards allow, followed for 10 s, or until he died, his target died or a new cover move began. The switch is the only difference between the arms.

| After the hand-back | Switch | Hand-backs | Without an `ATTACK` | Rounds in 10 s |
| --- | --- | ---: | ---: | ---: |
| `bench_attack` | off | 325 | 5% of the time | 1.95 |
| | on | 93 | 44% | 1.97 |
| 24 against 24, its smaller and larger relatives | off | 235 | 22% | 3.30 |
| | on | 85 | 89% | 3.95 |
| `bench_attack_codex`, the order moved behind the watch | off | 48 | 0% | 9.4 |
| | on | 48 | 5% | **4.0** |

In the attack benchmark he walks towards his formation until the leader sends him to attack again. In the large fights he takes up the squad's `MOVE` along its route. That is what a hand-back is meant to do, and what the `ATTACK` used to put off.

The last rows are a real loss of fire. That scene has a pair, a leader who may not fire, a `doFire` from the script and a target half hidden by a stone. The `ATTACK` is back at once, but he works his way to a new position. Neither the fights nor [the open field](../research/late_orders.md#orders-hidden-under-an-attack-24-december) show it.

| Whole fights, mean difference and standard error | Switch off → on | Off → off, same moment |
| --- | ---: | ---: |
| `bench_attack`, 24 fight pairs: rounds per attacker | 18.4 → 18.8 (+0.3, 1.0) | −0.3, 0.8 |
| ... share of time under an `ATTACK` | 0.74 → 0.71 (−0.03, 0.01) | +0.02, 0.02 |
| ... ground gained | 24.6 → 22.8 m (−1.8, 1.6) | +1.7, 1.8 |
| ... attackers alive of 6, 16 pairs | 4.1 → 3.5 (−0.6, 0.4) | −0.3, 0.4 |
| 24 against 24, 16 mission pairs: sustained standing | 0.43 → 0.42 (−0.01, 0.02) | +0.02, 0.01 |
| ... ground gained | 42.9 → 48.4 m (+5.5, 4.3) | −1.0, 6.6 |
| ... attackers alive | 0.63 → 0.73 (+0.10, 0.06) | −0.06, 0.08 |

None of the differences in ground, rounds or survivors is evidence of a change. Sixteen pairs would miss a loss of about 13 m or 0.18 in survivors.

Runs: `ab1-7ed800a932ec` and `ab1-73ce270eb1da` with controls `ab1-61ad70e8e6e0` and `ab1-b00a0ec80cdd`, `ab1-8e9402d0b021` with control `ab1-71a0909a00df`, `ab1-f8ffa25f8e96` for the attack openings.

**How often.** Two earlier runs against `a5bbf36` counted every hand-back: 106 of 180 came under an `ATTACK` in the attack and contact benchmarks (`ab1-464a464f7316`, three repeats), 83 of 1177 in sixteen missions of 24 against 24 (`ab1-c6955fcab793`). No fight gave an order there, so no order was found.

### `bench_attack_codex`

It gave its order at 22 s, between the hold's cap at 20 s and the maintenance round that ends the hold up to 3 s later. `gain` measured which came first. The order now comes at 28 s and the target dies at 31 s, with the same 11 s to walk in. **Every earlier reading of `gain` is in doubt**: `ab1-cbc4c8de87b4`, `ab1-8ad8e1cd4780`, `ab1-22eb86db9220`, `ab1-7b7667bd243c`, `ab1-ac6455ea0d2c`, `ab1-7d7834d21e21`, `ab1-3be52f9ea357`, `ab1-79a967af04fd` and `ab1-69fb8bdccec1`. Their other metrics are not touched by this. `gain` cannot be compared across the repair, and neither can `shots`, `links` and `protected`, which count over the whole window. `contact` has six seconds more to happen in.

### Suites

On the merge with master of 24 December, 2.22.154089, with a Headless Client. `hemtt check`, the build and the self-test passed.

| Run | Result |
| --- | --- |
| `--hc -j 4` | 95 of 96. `test_peek_arrival` failed at "step7 fire handoff". No script errors, `test_hc_locality` passed |
| `--hc -j 4 --fixed-shards` | 96 of 96, no script errors, `test_hc_locality` passed |
| Thirteen tests of cover holds, attacks, fire pauses and ownership, this build and `a5bbf36` side by side | both passed, one mission each |
| `test_peek_arrival` alone with a Headless Client, the same two builds side by side | both 6 of 6 |

`test_peek_arrival` fails by turns on the headless-client shard without this change: [2 of 3 full runs on v1.29](../research/suite_reliability.md#full-runs-of-23-december), on the same check. Its soldiers have `enableAttack` off, so no hand-back in it meets an `ATTACK`. Run alone it does not fail on either build, so the last row does not explain the failure.

### Open

- **For the maintainer:** is a soldier's break of some seconds in the engine's `ATTACK` after each hold a fair price for never losing an order? If not, the [first alternative](#alternatives) is the next thing to try, and the switch turns the change off.
- `claude/fire_order_release` replaces bCombat's `doFire` with `doTarget`. How that changes the share of time under an `ATTACK` was not measured with this change.
- Why Arma keeps a covered order in `bench_attack_codex` after a hand-back and loses it elsewhere is not known.
- No human playtest. Nothing at 60 fps, in a player's own mission, or with a framework that gives personal orders during a fight.

**Playtest.** On a mission with an AI squad attacking on RED, give one soldier behind cover a personal `doMove` from the debug console while he fights. He should set off when his hold ends, within about 20 s. It has gone wrong if he returns to his formation instead, if a soldier stands still after the fight in `STOP`, or if attacks look as if they lose heart: soldiers who leave cover drift back to the leader instead of pressing on.
