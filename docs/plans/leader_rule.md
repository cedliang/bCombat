# Letting a follower run while his leader runs to cover

[Decision roadmap](../decision_roadmap.md) · [Where the rule comes from](moving_start_build.md#why-a-man-whose-leader-runs-to-cover-gets-no-first-hop) · [Probes](../research/probes/leader_rule/README.md)

## Before the ambush panel

*Written and committed before its first run.*

**The question.** A follower's way to cover is clear for a direct run and his leader is on his way to cover too. Under the rule he walks first. Does the direct run bring him to his cover sooner and more often in a fight, without more hits, and without costing his leader or the squad anything?

**The run.** The ambush of a walking squad at 80 m, 12 missions at 60 frames a second and 12 at 30, nine squads each, both arms in every mission (`ambush_arms.sqf`).

**What is compared.** Seconds until he is 2 m nearer, the share that holds, hits in 20 s. For his leader the same three. Men lost a squad.

**The stop rule.** One panel, no second one. The run fails if its interval (95%) lies wholly on the bad side for one of these: hits in 20 s of the followers or of the leaders, the share of leaders that holds, men lost a squad. It also fails if more runs are given up as "order replaced" than walks. If a guard is merely undecided, the record says so.
