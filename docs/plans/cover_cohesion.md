# Cover hold distance in v1.27.1

[Roadmap](../decision_roadmap.md#formation-and-orders) · [Why soldiers leave](../workpad/leaving_cover.md) · Baseline `51b212f` (v1.27 gameplay)

## Scope and checks

The maintainer requested an 80 m default for the existing 25 m distance check. A soldier can reach shelter and immediately give back movement when already outside the limit. In the [archived CEH patrols](../workpad/leaving_cover.md#distance-at-the-start-of-a-detour), 30 of 46 such soldiers were already beyond 25 m at launch. The patrols had routes. These observations motivate the change but do not establish its effect on v1.27.

Change the shared horizontal distance to the movement anchor in [task_rejoin](../../addons/main/lib/task.sqf), including routed and player-led groups. At or inside 80 m, apply the other release checks. Beyond 80 m retain the existing distance release and hand-back through the owner. Leave mission and player orders, eligibility, suppression, leader departure, halt epochs, hold duration, search radius and slot costs unchanged. No new setting. A separated soldier may spend longer away from formation, especially while suppressed. The distance is a bCombat policy choice. The reported native Away indicator around 150 m remains unverified.

Check both sides of 80 m, ordinary earlier releases, mission replacement, player-led cover and regrouping after combat. Compare the released behaviour with a controlled gap during travel and retain the ordinary moving-leader case. Measure reaching the hold, why and when it ends, exposure and actual rejoin separately. Run the full HC suite, A/B and analyzer on the versioned build.
