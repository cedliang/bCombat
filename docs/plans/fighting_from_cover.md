# Fighting from an existing cover position

[Decision roadmap](../decision_roadmap.md#p5a) · [Shared design](using_cover.md#from-arrival-to-the-next-opening) · In progress on `codex/fighting_from_cover3` from `4a6fe43`

## Decision and scope

Can a stationary AI-led soldier who has just lost a view behind low cover recover it in time to respond, without giving up useful protection or a new order? Preserve the existing route, release checks, cover destination, hold cap, pressure recovery, player path, emergency reactions and walking peek. No new movements, animations or settings.

## Evidence before implementation

On master, maintenance runs rejoin first when free. A surviving hold permits initiative fire, never a voluntary walk or movement hand-back. The last task end (including the cover walk), incoming fire and the actor's last shot all restart the lull. Initiative tests nominal muzzle and eye heights against a perceived point **and** the target's live aim position. The fire task independently checks for a blocked base muzzle and tests raised sight to that live aim position every half second. It can miss an actual view or decline a look based on a change the observer never saw. Its normal weak stance ends with fire cleanup. Existing [ordinary successes](../research/cover_participation.md#vertical-initiative) and [short walk responses](peek_ownership.md#short-step-arrival) must survive.

## Proposed comparison

Measure real landings first. At existing initiative opportunities during a valid hold, compare continuing, waiting under pressure and an ordinary firing peek to one dated personal estimate. Keep shooting permission, actual visibility and safety independent. Test counting a quiet approach towards the lull only for a recoverable opening. Retain backoff after an attempt and preserve real fire and danger clocks. Prefer an actual working view, keep shelter at a sealed wall, and require a useful raised opening before spending a task. Preserve the fire executor, weak stance and existing cleanup on interruption or loss of locality. Recheck claim, duty, physical motion and assignment including real ATTACK. Never lengthen the hold to complete the action.

Use [the timing and restoration evidence](../workpad/cover_participation.md#when-to-end-the-pose) as the high-kneel comparison. Its better screening would have to offset delayed responses and an adjusted gait after missed restoration. Exclude it from this first experiment.

## Verification plan

Against master and same-build variation, seek repeatably earlier corroborated observation and impact-linked responses with at least partial screening during a short opportunity. Keep the sustained response, full torso, stationary exposure and order costs visible. Count every assignment. Reject an apparent gain from predicting unseen motion, repeated blind rises, stolen commands or ignoring failed approaches. Test fixed inputs, active interruption and locality alongside the full [verification workflow](../../tools/AGENTS.md). Damage, human command and animation quality need play.
