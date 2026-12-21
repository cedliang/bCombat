# Two playtests and a field comparison

22 December 2026 · [Coordinator index](README.md) · [Roadmap](../decision_roadmap.md#what-to-do-next) · [Original briefs and controls](fluidity_and_cover.md)

**Decision pending.** Two xhigh subagents finished independent branches. The coordinator recommends separate playtests. Neither has a recorded human verdict or approval to merge. The [combined evaluation](../plans/fluidity_cover_playtest.md) is available on its own branch. Check for newer instructions from the maintainer before acting. The independent benchmark assignment is underway.

## Pins and recovery

Use the full history of master. Last release `v1.28` points to `e70e63d`. The maintainer approved the [ATTACK synthesis](../plans/attack_tactical_authority_synthesis.md#integration-on-master) at `24f5542` for master, merged in `3092c49`. The common checkout for the experiments is `0aa4540434698e4d766aba5fb6b22267ba87d035`, with unchanged gameplay. Keep that exact control even after later documentation commits.

| Branch | Delivery | Playable code | Record on that branch |
| --- | --- | --- | --- |
| `codex/movement_fluidity` | `7596316` | `79c812f` | `docs/plans/movement_fluidity.md` |
| `codex/successive_cover` | `635fa43` | `dff3e70` | `docs/plans/successive_cover.md` |
| `codex/teamfight_benchmarks` | In progress on a separate host | Test the unchanged control first | `docs/plans/teamfight_benchmarks.md` in the developer checkout |

Neither prototype was published to origin. Both branch heads contain the tested addon tree. The ignored **`tmp/coordinator_handoff_0aa4540/bCombat-coordinator-0aa4540.zip`** in the original main checkout contains their Git bundle, a baseline mod, two unsigned kits, replays, logs, analyzer inputs and a branch inventory. The private successor prompt gives the SSH source. SHA-256 of the ZIP is `2101f3364911e7c9c94a41db8395987c0527d58deefa907147c774b061f21c31`. Preserve the originals. Use a new directory to unpack the archive and verify its checksums. The README explains the optional background bundle.

From a full clone with the prerequisite commit, read the local branches directly if available. Otherwise, from the repository root with the archive extracted at the path below, use this verified import. It keeps existing branches and worktrees intact.

```sh
D="$PWD/tmp/coordinator_handoff_0aa4540"
(cd "$D" && sha256sum -c SHA256SUMS)
git bundle verify "$D/prototypes.bundle"
git fetch --no-tags "$D/prototypes.bundle" 'refs/heads/codex/*:refs/remotes/handoff/codex/*'
git rev-parse handoff/codex/movement_fluidity handoff/codex/successive_cover
git show handoff/codex/movement_fluidity:docs/plans/movement_fluidity.md
git show handoff/codex/successive_cover:docs/plans/successive_cover.md
```

Open `bCombat_playtest_review.zip` separately. Its `independent-review.md` links the kits, controls and replays. The coordinator verified the PBO bytes against fresh Git builds and the mounted comparison builds, exercised the offline viewers in Chromium and restored the Git bundles into a repository starting with only master. The version banners are identical. Use one build per launch.

## Movement through a pause

**Play this first.** A follower with a live formation plan can renew it through a pause by the leader. An assigned target with a blocked lane need no longer prevent that. Existing personal orders, active engagement, locks, movement claims and hand-back retain priority. The implementation uses the existing unscheduled same-leader `doFollow` issuer and retains no movement history. It cannot free a soldier already attacking or following a leader who has switched to an owned STOP.

- In `ab1-6ad132b07f24`, at least four of six advanced together in 12.9% of samples on master and 23.4% on the candidate. Three fresh pairs each had open ground, staggered walls and two contact lanes. All 12 leader plans per build retained the edit. Short interruptions increased from 0.78 to 2.19 per 100 advancing metres. Most additional breaks were on quiet ground. RED restarts were weaker, largely before the first candidate command. Watch animation, spacing and the last man at ground level.
- The historical helper and candidate produced similar overlap in a separate experiment, 18.7% and 18.3%. Only 4/16 old leader plans followed the edited route against 16/16 on the candidate. If the new build looks choppy, try the 5.5 s renewal spacing control from `ab1-ecb3571de936`. It reduced brief interruptions but also gave up simultaneous progress.
- In the coordinator's six-versus-three NORMAL advance, four advancing together during contact rose from 3.1% to 6.8% in `ab1-7ecd38bfd930`. Three paired changes were +0.4, +7.4 and +3.5 percentage points. The same-build change was +1.6 points. A separate v1.25 comparison gave 2.9% against 9.3%. These are small undamaged VR comparisons with an initial sighting. No single regression boundary is established. See **Leader pauses** in `through_contact.html` and **Staggered walls / Old helper** in `motion.html`.

## Fighting from successive positions

**Try the fence with damage on.** During an eligible AI-led hold the initiative comparison can add a nearby low hard screen or return to duty to the existing alternatives. A clear view favours staying. Up to two voluntary moves use the original return duty, area and deadlines. Native ATTACK, a private return or stale personal evidence bars that trip. Brief memory discounts reversals. A single memory-off comparison interrupted by firing cannot establish its value.

- On `dff3e70`, 14/15 YELLOW and 6/6 RED blind assignments regained personal sight, against zero on master. Counts for any hit were the same. A hit from the held position with a clear view and at least one torso point screened occurred in 12/15 and 5/6. Requiring two points left **2/15 and 1/6**. These soldiers were nested in five YELLOW and two RED mission pairs. The opponent held fire, damage was off and barriers were introduced during the encounter. The exercise demonstrates a possible recovery. Its frequency and safety in ordinary battles are unknown.
- Three YELLOW soldiers reached a third hold and regained sight, with 0, 6 and 8 hits after arrival. In `observer.html` compare **Two transfers**, **Difficult landing** and **Slow return**. A 0.35 m landing error blocked a forecast opening. The earlier `8e23b53` aimed 0.55 m farther inside the wall and recovered no sight in six blind YELLOW assignments despite eight completed transfers. Keep the final build for play.
- All 21 route and order controls on each build showed the intended plan. Mean YELLOW progress fell from 38.6 to 31.7 m. One soldier on the candidate gained only 2.48 m towards a personal Move after a detour despite retaining the right point. No transfer was issued in that case. In the separate sparse advance `ab1-dbb96f884972`, no transition from an established hold directly to a travelling claim was sampled. Half-second sampling can miss one. Measure real opportunities before generalising either result.

## Qualification and next decisions

Both builds passed HEMTT, harness self-test, ten focused regressions each and HC locality. **No full suite passed.** Movement passed 83/85 twice. Cover passed 85/86 then 84/86. Across the runs the failures involved perception, initial ATTACK, interrupted travel or initial fire bearing. In the last run the missing bearing cascaded into 111 script diagnostic lines. All failed cases passed separately. The affected setups offer little evidence of a direct prototype command. Their intermittency and the observed travel failures remain unresolved. Keep the logs, verify failures on the intended integration build and separate missing prerequisites from actual travel. Hosted play, Zeus, JIP and transfers during combat remain human checks.

1. Get the maintainer's observations for each exact build. Prefer a fast, reversible gameplay revision where a visible shortcoming remains. Accept slower progress, some exposure or a benchmark loss when the trade improves the fight. Preserve editable squad routes, mission locks, perceived knowledge and current fire permissions. Keep one tactical valuation for YELLOW and RED.
2. Check for the benchmark handoff before starting any overlapping work. At inspection the branch was at `0aa4540` with an uncommitted plan marked in progress and no published tip. Verify actual implementation and fixture digest on arrival. Compare 24 versus 24 under damage using fresh mission pairs, same-build variation, observer cost, simulation speed, simultaneous progress, useful protected participation and actual order execution. Count how often each prototype could intervene. Keep the small reproductions too.
3. The maintainer authorised a separate combined evaluation. Preserve both standalone controls. The code edits affect separate functions in `predicates.sqf`. Reconcile overlapping documentation and test registrations. Check release from the second hold, leader movement, first free maintenance pass, a concurrent order edit and renewed fire. Combined automated results are in the evaluation record. Human acceptance remains open. Agree substantive merges with the maintainer.

## Branch disposition

At inspection 65 of 140 advertised origin heads were outside master history. Many are [older comparisons](prototypes.md#branch-disposition), including 51 cover policy experiments. Retain Recovery for a demonstrated compatibility problem. The fighting-from-cover source alternatives, ATTACK research and lease alternatives are references. The accepted syntheses are already in history. The two playtests plus 29 other local-only unmerged heads are preserved in separate bundles. The latter include the earlier move response, routed departures, opening reliability and hold-exit studies. Treat those as background unless new evidence reopens a decision. Never infer a merge queue from ancestry alone.
