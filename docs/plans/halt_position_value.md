# Keeping a working opening at a free halt

[Decision roadmap](../decision_roadmap.md#p4a) · [Shared design](using_cover.md#first-implementation-at-a-free-halt) · Candidate, 17 December 2026 · Base `c9f0af4` · `codex/halt_position_value`

## Decision and scope

An AI rifleman can see around the end of a wall with his torso screened. Will another few metres of cover justify losing that opportunity? The [position panel](../research/position_value.md) found that the ordinary Halt trip often traded observation and effective response for better shoulder protection. A blind mark less than a metre away had similar obstruction but no clear line out. A soldier behind a lower barrier gained a useful rise **after** moving. The [squad observations](../research/cover_departures.md) found few ordinary Halt requests and many blind holds. This experiment can only address a fresh Halt trip.

At the base, [halt_try](../../addons/main/lib/halt.sqf) charges one search after the existing eligibility checks. [find_cover_pos](../../addons/main/lib/cover.sqf) rejects close protection and compares destinations only. A missing winner or one outside the travel or mission bounds already produces no command. Keep these results, the ordinary candidate set and all movement and interruption rules. Preserve the opt-in player path and existing ATTACK outcome. No changes to reactive choices, Contact, holds, initiative, orders, settings or pose.

## Trial decision

1. Characterise the real search and observer first. Isolate any mechanical API change. Carry a single allowed anchor and the low hit distance through the search while preserving the close-cover veto. Keep the existing slot, radii, shortlist, path and engagement budgets. Charge the existing retry once, including when continuing.
2. For an eligible ordinary move, compare its exact final price against independent evidence of a working opening. Require a local low hit within 8 m, fresh personal `sight_fix`, current VIEW above the existing threshold from the actual eye to the perceived point, then nearby hard screening of pelvis, spine2 and spine3 against that point. Ignore people. At most one extra view and three hard rays, only if the destination can lose. A shot, a danger clock and a group report confer no extra credit.
3. Offer [utility_best](../../addons/main/lib/utility.sqf) the current position first at the existing low hard-cover price (45), with no additional bonus. At 42.82 keep the working edge. Close the view, expose the torso or offer a 52-point destination and the ordinary trip still wins. Holding fire forbids fire. Staying makes no claim about lane safety or future shots.
4. Continuing returns without a command, task, claim, reservation, new memory or commitment. A later initiative move or urgent reaction remains independent. Recheck orders, epoch, task, owner, locality and destination before admitting movement after scheduled work. A new order wins. Keep the [existing executor and release](../command_ownership.md) and reserve only on admission. Link debug observations to subsequent owner events without overwriting reactive decisions.

## Verification and handoff

Extend the Halt regression and benchmark with actual and changed openings, blind shelter, cheaper false positives and exposed controls. Check ties, skipped work, repeat decisions, order replacement, ordinary rise, urgency and preserved player and ATTACK behaviour. Use [the test workflow](../../tools/AGENTS.md), fresh servers, focused repeats, full HC, full A/B and matching A/A, with [analyzer review](../../tools/benchmark_analysis.md#standard-behaviour-review). Count useful protected observation and responses together with partial exposure, lost protection and progress on the next duty. Compare over six seconds and the full encounter. Keep the original research fixtures pinned.

Require useful participation under opposition, protection from exposure and timely obedience. Reject inert exposure, damaged safety, lost orders or a gain attributable solely to instrumentation. A human playtest of the fixed revision still needs the quiet edge, pressure changes, a lost opening, a new threat, a departing leader and player/mission orders in SP and MP.
