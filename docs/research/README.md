# bCombat research

Independent investigations that can run alongside the [decision roadmap](../decision_roadmap.md). The output is evidence that can change a design decision. The roadmap sets implementation priorities.

**Start here.** For an open research assignment, take the first Ready investigation. For a named assignment, open that brief directly. Read the [project guide](../../AGENTS.md) and [documentation guide](../AGENTS.md). Each linked brief becomes its own report. No probe results are implied by a brief.

**Engine scope.** The seven engine studies below measured **Arma 3 2.22.154089 Stable, Linux x64**. Loaded comparisons used bCombat v1.25 and CBA 3.20.0.261124. Check the [engine build index](engine_builds/README.md) for later results. Use the [replay guide](engine_builds/replay.md) to compare a new binary with the original controls.

## Queue

| Order | Investigation | Question the result should settle | State |
| --- | --- | --- | --- |
| 1 | [Engine knowledge](engine_knowledge.md) | Which observations distinguish a personal sighting, shared report and remembered position? | Complete |
| 2 | [Movement semantics](movement_semantics.md) | Can we tell short arrival, delayed start and command replacement apart? | Complete |
| 3 | [Event delivery](event_delivery.md) | Where and when do candidate engine events arrive relative to changes in state? | Complete |
| 4 | [Unstuck ablation](unstuck_ablation.md) | Does legacy movement recovery help more often than it interrupts valid plans? | Complete |
| 5 | [Benchmark reliability](benchmark_reliability.md) | Which outcomes repeat, and how much variation does the harness introduce? | Complete |
| 6 | [Performance profile](performance_profile.md) | Which calls dominate busy frames as the mission grows? | Complete |
| 7 | [Native formation](native_formation.md) | Where does native behaviour already meet our goals? | Complete |
| Independent | [Utility AI literature](utility_ai_literature.md) | Which published decision techniques merit a controlled trial? | Complete |

The initial v1.25 series is complete. Each report opens with its findings and limits. The [fixture index](probes/README.md#choose-a-fixture) links to the reproduction instructions. Recheck a result when the engine, fixture or relevant mod code changes.

### Current gameplay investigations

| Investigation | Decision | Runtime and harness | State |
| --- | --- | --- | --- |
| [Simulation speed](time_acceleration.md) | Which benchmarks can run faster and what changes with an idle client? | Linux 2.22 · `6eb6de8` · [replay](probes/time_acceleration/README.md) | Complete |
| [Frame rate and host CPU](benchmark_frame_rate.md) | Which idle cap matches a connected server and when does the host run out of CPU? | Linux 2.22 · `6eb6de8` · [replay](probes/time_acceleration/README.md#normal-speed-and-host-cpu) | Complete |
| [Harness speed](harness_speed.md) | Does a benchmark conclusion depend on the idle frame cap, can the Headless Client tests be split deterministically, and does launch pacing pay on this host? | `527e4d9`, `72629aa`, `c95a855` on harness `claude/harness_speed` · [handoff](probes/harness_speed/HANDOFF.md) | Complete |
| [Maintenance decisions](maintenance_decisions.md) | During a halt, does call order cost a useful alternative or cause a needless second move? | P2 candidate `c4c1926` | Complete |
| [Cover movement under fire](cover_freeze.md) | What holds a stationary soldier after a move is issued, and what gets them moving? | Unloaded engine, `5354485`, `c4c1926` and [confirmation on `7ac4152`](cover_freeze.md#confirmation-on-the-playtested-build) | Complete |
| [Reachable cover](reachable_cover.md) | Can a better approach score replace costly checks of extra wall-end destinations? | v1.26 `9ad144b`, harness `8098148` · [replay](probes/reachable_cover/README.md) | Complete |
| [Participation from cover](cover_participation.md) | Can a soldier stay informed and active from shelter, and keep following orders? | `e98f9f6` and v1.26 `9ad144b` · [replay](probes/cover_participation/README.md) | Complete · [independent study and recount](cover_participation.md#what-the-independent-investigation-changes) · [coordinator brief](probes/cover_participation/HANDOFF.md) |
| [Cover travel during ATTACK](attack_launch.md) | Does uninterrupted travel need a further execution change before playtest? | v1.26 `9ad144b` and held `23b407c`, runner `8098148` | Inconclusive |
| [Movement authority](movement_authority.md) | What can the local owner detect, interrupt and safely return to? | Unloaded engine, v1.26 `9ad144b` and launch candidate `23b407c` | Complete |
| [Cover and the next mission turn](cover_return.md) | Can a leader safely divert while its partner takes cover? | v1.26, waypoint parent and merged launch at `cfe2799` · [replay](probes/cover_return/README.md) | Complete |
| [Reactive cover and mission movement](cover_policy.md) | Which useful detours can survive a later change of orders? | v1.26 and variants of `cfe2799` · [replay](probes/cover_policy/README.md) | Complete · [five-build comparison](../plans/cover_policy.md#close-of-measurement) · [CEH released in v1.27](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) |
| [Animation queues](animation_queue.md) | Can pending animation or playback distinguish movement pauses from ordinary travel? | Unloaded engine and `7ac4152` on harness `5354485` | Complete |
| [Formation paths](formation_path.md) | Does an intermediate stop follow the formation destination when only the leader placement changes? | `7ac4152` on harness `5354485` | Complete |
| [Cover path handover](cover_path_handover.md) | Does an opposing order override formation travel, and when do final hop attempts run out? | `7ac4152` on harness `5354485` | Complete |
| [Same-batch competing contact opportunities](contact_opportunities.md) | Does single-event danger-queue selection lose enough usable same-batch opportunities on defaults to justify a selector? | Unreleased `e98f9f6`, branch start `cfe2799` · [replay](probes/contact_opportunities/README.md) | Complete |
| [Leaving cover](cover_departures.md) · [Posture at release](probes/cover_departures/exit/README.md) | Which decisions cost a useful position in larger fights? | v1.27.1 `3eaebab` | Complete |
| [Recognising a productive position](position_value.md) | Which evidence can a soldier use before choosing to move? | v1.27.1 `3eaebab` | Complete |
| [Native group turns](probes/group_turn/README.md) | Can replaying a point change the next group order without combat? | Native · v1.27.1 harness | Complete |
| [Native lateral adjustment](native_lateral_adjustment.md) | Can a kneeling soldier use the game's own lean round the end of cover, and undo it? When is it useful in practice? | Engine 2.22, `6123611`, `1f86e8e`, `f8f392b` and `978a05c` · [replay](probes/native_lateral_adjustment/README.md) | Complete · [released experiment](../plans/native_lateral_adjustment.md) in v1.28, off by default |
| [Individual ATTACK travel and retention](attack_tactical_authority_codex.md) | Which cover trips warrant interrupting engagement and when is a brief stay beneficial? | `ceb886e` and variants · [replay](probes/attack_tactical_authority_codex/README.md) | Complete · [combined integration](../plans/attack_tactical_authority_synthesis.md#integration-on-master) |
| [Squad movement in towns](town_fluidity.md) | How does the combined playtest build move through dense towns compared with v1.25, and what does each give up? | v1.25 `527e4d9`, master `5f6d839` and combined `f65a95a` · [replay](probes/town_fluidity/README.md) | Complete |
| [Moving faster in COMBAT in towns](combat_strides.md) | Can squads in COMBAT reach v1.25's pace in dense towns and still follow a moved waypoint? | v1.25 `527e4d9`, combined `f65a95a` and long strides `99febf8` · [replay](probes/town_fluidity/README.md) | Complete · [built for playtest](../plans/long_strides.md) |
| [Movement execution under fire](movement_execution.md) | Can a soldier be carried to cover while the engine holds his walk, without losing mission orders? | `9c64f6f` · [replay](probes/movement_execution/README.md) | Complete · [merged](../plans/steady_travel.md#integration-on-master) |
| [Full-suite reliability](suite_reliability.md) | Why does the full suite fail by turns on one machine, and how should a full run be judged? | Master `c95a855` (1.28) and branch `claude/suite_reliability` · [replay](probes/suite_reliability/README.md) | Complete · [judging a full run](suite_reliability.md#judging-a-full-run) |
| [Frame rate and clocks](frame_rate_audit.md) | What in the mod changes with the server's frame rate or with the clock it reads? | Code read at `d7e1241`, probes on `67a037c` with runner `7f4778e` · [replay](probes/clock_margins/README.md) | Two of ten findings run and reproduced · [cover timers fixed](../plans/clock_margins.md) · [planner life measured, not changed](frame_rate_audit.md#route-answers) · [how often it happens in play is open](frame_rate_audit.md#how-often-it-happens-in-play) |
| [Larger fights on current master](larger_fights_baseline.md) | Does current master still stand still more than v1.25 during contact in a 24 against 24 assault, in which phase, and who carries it? | v1.25 `527e4d9`, master `c95a855`, `5f6d839` and hand-back `28bd50b` on the teamfight harness `claude/teamfight_harness` · [replay](probes/larger_fights_baseline/README.md) | Complete |
| [Four closed prototypes for movement and fire under contact](closed_contact_prototypes.md) | Did a bound along the route, a preference for cover ahead, covering fire or long strides under Arma's alarm get a squad in contact moving? | `claude/advance_under_contact` `707a734`, `claude/cover_ahead` `8749645`, `claude/covering_fire` `8273776` and `claude/alarm_strides` `b7fd837`, none merged | Closed 23 December 2026 · negative · [what would justify trying again](closed_contact_prototypes.md#how-far-these-negatives-reach) |
| [Ground ahead of a follower who has stopped](follower_bound.md) | Does a follower who sits in cover after the shooting has stopped, or stands near his slot late in a fight, have protected ground ahead to move to on his own? | Master `67a037c` on harness `7f4778e` · [replay](follower_bound.md#reproduction) | Complete · negative, no prototype built · [the charge for coming closer](follower_bound.md#the-charge-for-coming-closer-to-the-threat) |
| [What v1.25 did for the standing leader](late_stall_origin.md) | Why does master's squad leader stand longer than v1.25's in a 24 v 24 assault, and what would restore the difference within the charter? | v1.25 `527e4d9`, master `c95a855`, control `5f6d839`, four measurement arms · [replay](probes/late_stall_origin/README.md) | Settled by experiment at 30 fps, the whole force unproven at 60 · awaiting the maintainer's decision · [handoff](probes/late_stall_origin/HANDOFF.md) |
| [Late orders after a hand-back](late_orders.md) | Is `test_hc_locality`'s late walk after the round trip to the headless client bCombat's or the engine's, and does a cover `moveTo` under `ATTACK` survive its `doStop`? | Branch `claude/late_orders` from `c1302e7`, addon unchanged · [replay](probes/late_orders/README.md) | Complete, reviewed and corrected on `claude/test_reliability`: the hand-back is the engine's. K2 was bCombat's and is [fixed there](../plans/cover_leg_end.md). Covers `test_initiative`, `test_cover_launch_waypoints`, `test_lean` and `test_edge_response` too |
| [What aiming and spotting skill buy](skill_hit_curve.md) | How many hits does a soldier lose through the aim that bCombat's suppression takes, what does the lower spotting cost him, and why else does he miss under fire? | Unloaded engine and master `67a037c` · [replay](probes/skill_hit_curve/README.md) | Complete · [the penalty in hits](skill_hit_curve.md#from-the-penalty-to-the-hits-lost-under-fire), [the change of posture](skill_hit_curve.md#what-the-rest-of-the-loss-is) |
| [Fire at an enemy out of sight](unseen_fire.md) | Can a soldier deliver sustained fire at a place he remembers, from his own knowledge only, and can it be owned and ended? Includes a review of the fire-effect study | Plain Arma and v1.29 `67a037c` · [replay](probes/unseen_fire/README.md) | Complete · it can, and [a prototype built on it](closed_contact_prototypes.md#second-attempt-fire-at-a-remembered-place) found no use for it in a fight |
| [bCombat's own burst at an enemy out of view](unseen_suppress.md) | Does `bcombat_fnc_suppress` fire at an enemy the soldier cannot see, how often is it asked to, and is it worth repairing? | Master `6ce9de3` · [replay](probes/unseen_fire/README.md#bcombats-own-burst) | Complete · it mostly does not in large fights, and that costs almost nothing, so no repair was built |
| [Framework compatibility](framework_compatibility.md) | Where do Antistasi, ACE, ZEN and CBA conflict with what bCombat does to infantry? | Sources read against `d7e1241`, two conflicts and locality run on v1.29 `67a037c` · [replay](probes/framework_compatibility/README.md) | Two conflicts reproduced and [fixed](../plans/framework_guards.md) on `claude/framework_guards`. The rest read only |
| [Comparisons with "plain Arma", run again](true_arma_arms.md) | What do the records' plain-Arma arms show when the soldier is truly Arma's, and which conclusions change? | v1.29 `67a037c`, fallback fix `73df3ae`, hand-back `28bd50b` · [replay](probes/true_arma_arms/README.md) | Complete · includes [a trap in benchmarks that reuse ground](true_arma_arms.md#a-trap-for-benchmark-authors-ground-that-has-seen-a-fight) |
| [Ground that has seen a fight](used_ground.md) | What does an earlier scene leave behind, how far and how long does it reach, and which benchmark figures does it touch? | v1.29 `956b3c3` · [probe](probes/used_ground/README.md) | Complete · Arma remembers enemies who were deleted alive and walks around them, with or without the mod |

These studies use different gameplay baselines. Keep the original engine replays pinned. Record the report and probe revision separately from the build being observed.

## Work from a fixed baseline

- The initial series targets **v1.25 at `527e4d9`**. The completed research checkout is `codex/engine_research` at `5f572e0`. Its gameplay and harness remain pinned. Use a separate replay worktree for engine comparisons. Master contains later gameplay changes. Record both the worktree revision and the executable baseline. Check for drift before probing.

  ```sh
  git rev-parse HEAD
  git status --short
  git diff --stat 527e4d9 -- addons tools ':!**/AGENTS.md'
  ```

  Inspect any differences, including untracked files. If runtime sources differ, use a clean baseline checkout for the experiment or identify the actual revision tested. Never label results from a moving `master` as v1.25. For comparisons pin both refs and identify the fixture revision separately.
- Keep production code, other worktrees, the default test registry and existing assertions intact. Use isolated, opt-in probes. For reproducibility, preserve a small fixture or patch with run instructions under `docs/research/probes/<topic>/` when needed. Apply temporary wiring only in the research checkout and remove your wiring after the experiment. Do not commit generated logs, local caches, packed missions or binaries.
- Load the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md) and [test guide](../../tools/AGENTS.md) before writing or running probes. Prefer existing logs and narrowly filtered fixtures. Start with one worker (`-j 1`) and short batches. Coordinate before load tests. Record overlapping work that could distort timings. Stop or postpone timing measurements when the host is busy.

## Run one investigation

1. **Scope.** Mark the queue row In progress in your worktree. State the decision, competing explanations and smallest experiment that could distinguish them. Search existing probes and records first. For a new subject, use [the report template](_template.md) and add a row here.
2. **Calibrate.** Verify that the expected stimulus occurred and the control can distinguish it. Record the mod settings, actual engine build, machine roles, locality, scene, sampling interval and any instrumentation. Keep ground truth in the observer. Account for effects of the observer itself.
3. **Compare.** Change one factor at a time. Start with a small pilot. Repeat ambiguous or consequential results independently. Separate invalid fixtures, script errors and timeouts from successful observations. Report the denominator and exceptions. A single missed callback does not establish that an event never fires.
4. **Stop.** End when the brief's question is answered to the stated scope or further runs cannot distinguish the alternatives. On a blocker, record the missing capability and the smallest next check. Persistent work should not loop on unchanged inputs.
5. **Hand off.** Keep one current resume note in the report with the last verified result, commands, pending work and next action. On closure, lead with the answer, confidence, limits and one implication. Update the queue to Complete, Inconclusive or Blocked and mark the next queued study Ready if appropriate. Keep negative results. Leave behavioural proposals and adoption decisions to the implementation plan.

Keep the queue short. Cite a report by path and section from a later plan. A focused probe establishes only the behaviour it exercised. Production and harness changes still follow the normal verification workflow.
