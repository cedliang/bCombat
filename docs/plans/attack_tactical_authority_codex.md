# Native ATTACK and the soldier's use of cover · Codex

Historical record of the independent Codex candidate. See [the combined playtest plan](attack_tactical_authority_synthesis.md) for the current implementation and verification.

[ATTACK as an objective](../decision_roadmap.md#attack-as-an-objective) · Contributor investigation, 21 December 2026 · `codex/attack_tactical_authority_codex` from `ceb886e9e97ce8be49ad704b229d7687ddd8e11e`

## Plan before implementation

The planner can still report the right goal while the attacker walks away. Conversely a departure sometimes earns the first view. The coordinator's review of the studies at 7bf6152, 96315a8 and 8e6e85d found 8/45 physical arrivals for already attacking non-hop claims versus 13/27 with the prototype at 3a0f7c0. Of 40 displaced holds only three had screened sight at the first stationary sample, and 15 gained sight only after leaving.

1. Reproduce the buried Move, STOP and doFollow sequence with and without the mod. Determine exactly what becomes visible inside an unscheduled BLUE change. Compare immediate restore, one frame and longer, body travel and time to re-engage. Try one intervention at a committed AI-led planner leg. Prefer no delayed or remote restoration. Preserve direct hops and the old fallback, yield to surfaced orders, retire discretionary extension rights on intervention. No hold-only authority over a lost position.
2. At a real stationary hold, compare native departure to briefly protecting actual useful participation or acute recovery against one perceived threat. Reconsider while it matters, yield when sight or safety changes. Use existing ownership, deadlines and permission checks. Oppose unnecessary attack cancellation, stale positions, a second speed owner and any veto of a replacement order. Preserve player Engage, group policy, scripted restrictions, voluntary reactions and cleanup across preemption, death and transfer.
3. Use isolated controls, automated regression and repeated pinned A/B with same-build controls. Separate controller verdicts from body distance, screened sight and linked fire, engagement recovery and progress. Inspect independent and combined mechanisms, exposure, stationary time, loss and subsequent obedience. Reject restraint if the only benefit is immobility or it costs safe hand-back. Record failures and leave subjective acceptance to playtesting.

## Implemented choice

[Measurements and counterexamples](../research/attack_tactical_authority_codex.md) · [Probes](../research/probes/attack_tactical_authority_codex/README.md) · [Command ownership](../command_ownership.md#21-inside-the-task-registry)

**Playtest build `a5a92aaaab78077cdceb599941b1e0d38af27313`.** The earlier blanket interruption of fresh reactive planner legs at `2491600` cost contact in the [withdrawal control](../research/attack_tactical_authority_codex.md#withdrawing-opponent).

**Keep the engagement objective.** The cover decision has already compared pressing on with a detour. Honour its commitment on the first planner leg, at the point native steering matters. A soldier arriving behind a wall faces a different question. Allow a brief delay while the actual position offers something worth protecting. Leave the rest of the hold to the existing task, ordinary initiative and Arma.

### Travel

- [Cover launch and travel](../../addons/main/lib/task.sqf) pass one extra fact with the local launch arguments. Only a fresh claim without an inherited hold may interrupt. A hit or a fresh decision after confirmed attack drag qualifies. For incoming fire require suppression above 25 or more than the normal hop range (12 m) remaining. The withdrawal control below motivated the shorter-leg exception. Keep maintenance, scripted requests, contact, halt and a new attack after issuing a MOVE on their prior paths. A direct hop needs no planner. An unfinished initial hop can use the same first leg, before PATH and MOVE are restored. A later snap already has a planner order.
- The [permission check](../../addons/main/lib/predicates.sqf) requires local eligible AI and leadership, detail range, both modes YELLOW or RED, a free or ordinary assault route, cover eligibility, the borrowed targeting features in this task's snapshot and no conflicting speed, fire, suppression or AUTOCOMBAT restrictions. A player-led group keeps the parent's existing cover behaviour. The fallback includes the original moveTo, drag and retry limits. A new ATTACK over our doMove could hide either our own movement or another command. A second cancellation cannot resolve that ambiguity.
- In one unscheduled call, spend any discretionary review, save the individual mode, set BLUE, read the command, then restore locally if still alive and BLUE. Read again and recheck the permissions before issue. There is no wait, group write, saved combat mode on the actor, targeting repair or remote continuation. MOVE, STOP, JOIN or another revealed order wins regardless of destination. Release the reservation and claim, then end this task without a hand-back. The post-claim cooldown can stand even on a refusal. Only an empty stack after cancellation gives the ordinary doMove path. The engagement can return on its own schedule.
- `attack` owner entries distinguish interruption and yield, including the exposed command. Use subsequent `cover` entries for actual issue and ending. The absence of a command does not establish authorship. An observable replacement after issue still goes through the ordinary cover watcher and order checks. The editable waypoint convention, three-frame STOP ambiguity and concealed later-order risk at hand-back are unchanged.

### Retention

- At first hold initialization the [owner](../../addons/main/lib/owner.sqf) captures body position and route identity for a local callback. No new movement claim. Only a free or MOVE duty can qualify. Watch a visible STOP at half-second intervals until ATTACK. At ATTACK, reassess every 0.2 s for up to four seconds to find an opportunity. Movement beyond 1.5 m, expiry, a conflicting task, control change, speed cap, changed route, retained cleanup or other veto retires the opportunity. A stale callback must still match the original array by reference. There is no idle global scan.
- At less than 0.5 m/s use one native focus with fresh precise perceived evidence and compatible assignment. Count actual nearby occlusion to three animated torso points. Two required. Firing needs current personal sight, range, weapon, VIEW, estimated muzzle clearance and line safety. Shelter without sight needs active suppression over 25, incoming fire within the original quiet window, recovery enabled and the same threat that justified the hold. This does not protect against an unidentified or different shooter. No ground-truth decision ray.
- [The existing expiry comparison](../../addons/main/lib/utility.sqf) prices progress at 0.25 × (25 + 15 × disposition) plus up to ten points for falling behind. A usable opening earns 15. Recovery earns suppression × (0.4 − 0.2 × disposition). Take the best, resume on ties. At disposition 0.5 and zero lost ground, a screened shot or recovery at 60 wins over 8.125. Block the shot at low pressure and departure wins. A changed duty always vetoes. This uses the existing short delay valuation, with no separately calibrated value of finding another view.
- The winning hold uses a single speed limit of 0.01 m/s. This preserved native aim in the fixture and distinguishes a subsequent mission zero. Never reapply. Reprice until the earlier of three seconds or the ordinary cap. Release at the next check on loss of the opportunity or focus. Callback and engine scheduling can overshoot. A non-fire task or physical fire pause releases before saving speed. Cover release or a new claim also relinquishes speed. The ordinary snapshot helper preserves a different mission value, including zero. A mission independently setting 0.01 is indistinguishable. Locality gain consumes a matching local snapshot and never recreates the former hold. Death discards the snapshot.
- A rise, reactive fire or suppressive response still belongs to the existing controller. A voluntary look cannot manufacture a usable view by claiming a future stance. An actual view recovered while the checks are live may qualify. The existing prohibition on an edge walk under ATTACK stands. A borrowed AUTOTARGET, lean or existing pause can exclude this new pause. Neither intervention buys the ten-second reassessment extension. Each spends eligibility when intervening. A hold recorded solely for cleanup never authorizes attack cancellation.

### Review boundaries

Use `26ea73a`, `2491600` and `a5a92aa` for travel and `e843f0a` with `bcbdbce` for retention. Apply each series in order. `bfddb9b` and `6731650` carry the joint regression and benchmark fixtures. Keep both test commits for the combined build. Adapt the tests if adopting only one mechanism. The hold-only analytical snapshot was made by applying the production diff of `e843f0a` alone to the pinned parent. It is not a branch for integration. No production setting was added. These defaults are for this evaluation only.

## Verification and decision

**Recommend a provisional playtest with both changes.** Keep the travel series together including the short quiet exemption. The tighter rule earned 29/32 physical visits in the controlled withdrawal versus 23/32 parent, with 27/32 regaining sight versus 30/32 parent and 11/32 broad. Four of four interventions visited and arrived in the primary playtest field panel. Both additional interventions in the separate rerun timed out. Among *all* claims already attacking the main field panel was worse, 28/48 visits versus 40/61. Do not generalise the conditional success. The eight pauses protected recovery, yet rarely coincided with observation. Retain the pause separately for a human comparison, with a lower bar for removing it than the travel correction. Do not infer a release or integration decision.

### Regression

HEMTT 1.22.0 check and no-bin build, harness self-test, 55 analyzer tests and the full dedicated server plus HC suite passed on dev2. The gameplay build at `a5a92aaaab78077cdceb599941b1e0d38af27313` produced `bcombat_main.pbo` SHA-256 `ccaa58bab9a7631c56ea24e119068ef7999e6e95736c56a113b4edabf0f1746e`. Full run `24224b59` passed 85/85 across ten shards, including HC locality, with zero skips or harness script diagnostics. The raw server logs include the standard allowlisted pre-mission Linux warning for a3_characters_f. Earlier `2491600` also passed 85/85 in `c622fc19`. The two new tests each passed all ten final copies in `dbae9c61`, including real HC ownership and round-trip speed restoration.

Keep the unsuccessful pilots. A synchronous assertion before Killed ran failed on every copy of `0fcec98e` with “snapshot retired on death”. Unstable attack setup and overlapping fire also occurred. Waiting for death and testing underlying orders after target death left 8/10 HC and 9/10 server passes in `fb02652b`. Two actors had speed zero when the pause was requested. Isolate that permission test from native contact, wait for settings and use the direct planner fixture for hits. The corrected tests passed 10/10 in `1b674f02`, `add85213` and the final run. The diagnostic permission fixture independently checked 24/24 first dispatches. The early player simulation applied its stub too widely. The corrected mixed fixture and missing private plans are in the [report](../research/attack_tactical_authority_codex.md#controlled-compatibility).

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py --no-build --hc -k attack_codex --repeat 10 --timeout 500
python3 tools/test_analyze_benchmarks.py
```

### Benchmarks against the assigned parent

[Selected analyzer inputs](../benchmarks/attack_tactical_authority_codex/index.json). Run the command below with `ceb886e` twice and two repeats for the control, or substitute `2491600` for the broader experiment. Reuse only the original directories with the names below for the saved comparison.

```sh
python3 tools/run_tests.py ab --base ceb886e --head a5a92aa -j 18 --repeat 3 \
  -k bench_attack,bench_advance,bench_cover_hold,bench_hold_posture,bench_cover_reassessment,bench_fighting_from_cover \
  --scenario attack_red,attack_openings_codex,hold_geometry,hold_lanes,member_damage,member_recovery,advance_normal_damage,advance_full,squad_leader_moves
A=docs/benchmarks/attack_tactical_authority_codex
python3 tools/analyze_benchmarks.py "$A/ab1-8ad8e1cd4780" "$A/ab1-cbc4c8de87b4" --baseline ceb886e --noise "$A/ab1-22eb86db9220"
```

The parent PBO was `8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94`, broad `76dba248b6f36d12e70c236c45947766b865edb331a3bec8df0e9fb99527588c`, playtest as above. All three manifested runs were healthy and compatible, 272/272 comparable metrics each with matching control coverage, no exclusions. Fixture revisions `6731650` (A/A), `2491600` and `a5a92aa` flagged dirty during work on the study and documentation, with identical mission digest `cf03e650a2d6cd45d08306bcd71763e70c2381b07c0ac67c4e4e7feed62c68e1`. All mounted builds were Git refs. Scenario settings as supplied in the fixtures. The separate pilot `ab1-be1ffc84f8e3` used the in-development openings mission with `e843f0a` and three repeats, 12/12 metrics, no matching A/A. Protected links averaged 1.33 to 1.42, maximum drift 3.13 to 3.35 m. Exclude it from pooling.

| Playtest against parent | Observations | Contrary evidence and variation |
| --- | --- | --- |
| Heavy RED, six trials each | Requests per west soldier 0.528 to 0.640. Arrivals 0.110 to 0.362, higher all three repeats (+0.090 to +0.415, A/A +0.003). Tracer loss share 0.665 on 4/6 to 0.196 on 5/6. | Shots 24.03 to 18.73, mixed signs. West living 3.17 to 3.50. East living 2.83 to 4.00, higher all three, A/A unchanged. Idle hold fraction 0.003 to 0.037. |
| RED, six trials per condition and side | Undamaged arrivals 0.445 to 0.693. Loss share 0.138 to 0.067. Mixed repeats. | Firing 22.88 to 19.63, lower all three but A/A −10.78. With damage, arrivals 0.388 to 0.333, losses 0.083 to 0.112, west living unchanged at 5.17. |
| Screened openings, 24 each | Four logged firing pauses. Mean first-eight-second drift 3.34 to 2.78 m, lower all three. Total linked rounds 119 to 139. Contact 22/24 to 24/24. | Protected links 39 to 42, mixed signs, A/A −1.125 per soldier. Later withdrawal gain 17.57 to 11.48 m. Contact is the first qualifying sight after the change, without requiring verified prior loss. Prefer the separate withdrawal control. |
| Advance, six each | With damage, rounds 13.38 to 20.62, higher all three. Living unchanged at 5.33. | Mean gain 61.82 to 45.68 m, lower all three, A/A −9.65. Stationary exposure 0.117 to 0.162. FULL without damage 53.80 to 44.42 m, lower all three, A/A +8.08. |
| Hold and posture | Moving leader, 12 each, exposure afterwards 0.525 to 0.397. Posture peak drift 2.34 to 2.20 m over 24 each. | Rejoined 10/12 to 6/12, A/A unchanged on average. Attack-and-order progress 4.13 to 1.67 m in the three measured geometry lanes per side out of 21, mixed signs. |
| Reassessment | Recovery links 7.56 to 12.56 across nine trials per side. | Damage links 17 to 15 over three trials each. Private gain measured 3/3 versus 2/3. Candidate higher on the conditional mean but lower in both paired repeats. |

*Added 24 December 2026.* Disregard the "later withdrawal gain" in the screened-openings row. That benchmark gave its order 22 s into a cover hold that may last 20 s and is ended by a check every 3 s, so `gain` measured whether the hold ended before the order, not the build. Across the six archived runs of this record and its synthesis it reads −0.03, −6.08, +1.23, −5.05, −1.34 and +5.75 m. No recommendation here rested on it. [Cause and repair](../workpad/evening_round.md#the-end-of-a-hold-that-kept-a-missions-order-under-review).

On the broader build, heavy-fire arrivals also increased in all three repeats (0.36 to 0.58), yet loss share rose from 0.205 to 0.238. Screened openings had equal protected totals of 39 over 24 per side. Normal damage advance fell 9.5 m. These runs vary enough that even an apparent benefit in all repeats needs a mechanism check. The decision against broad cancellation rests primarily on lost contact.

### Handoff

No human playtesting. Compare quiet 8 m and long 18 m moves, a broken view on a flank, a suppressed rifleman behind a solid wall and an actual screened angle, renewed shots during a rise, a route edit, another private Move, Stop and return. Watch sight, actual path and shooting after the enemy moves. Listen for radio effects. Verify player Engage, Zeus takeover and release, SP, hosted MP, human JIP and a real transfer overlapping restraint. Keep the parent's editable waypoint policy under separate review from hidden commands. The provisional build and replay are under `tmp/attack_tactical_authority_codex/`. Leave integration to the coordinator.
