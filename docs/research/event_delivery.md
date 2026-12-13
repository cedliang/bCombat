# Engine event delivery and locality

[Research queue](README.md) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Deferred engine integration](../decision_roadmap.md#5-deferred-opportunities) · [Probe](probes/events/probe.sqf)

## Answer

**Keep the hearing relay.** In isolated native tests the HC received both direct notifications near its slot and neither at the distant site even with its own AI 120 m from the source. Moving the slot reversed which site lost delivery. In full-detail v1.25 the bus delivered all eight missing remote events, and the nearby listener acquired the expected alert. This is a dedicated-plus-HC result.

**Check the actor on its owner.** A remote scripted stop gave the issuer a local group callback while the owner retained MOVE. Across migration an actor could then walk to that point while showing STOP. The first member's Local callback also preceded agreement on group locality. These are counterexamples to making movement hand-back depend on one event or label.

**Use knowledge callbacks only as a reason to look again locally.** A replica gained a sight time while its owner remained unaware. The first callback could precede all the useful fields, and a later personal sighting, loss or reacquisition could be silent. A civilian and even concrete walls generated callbacks. A [zero sight time](#two-kinds-of-unknown) also appeared before any verified acquisition. See [the split-view control](#whose-sighting-is-it) and [the personal sighting test](#a-new-personal-sighting-of-a-known-subject).

**Separate group bookkeeping from what each survivor knows.** [UnitKilled](#group-loss) identified all 76 administrative losses on the owner. A member could still be in the roster long after that callback, and a living leader could already have been replaced. Crediting an actor in the event established neither personal sight nor a per-member casualty cue.

**Keep separate tests for scripted and automatic effects.** A [non-local object could emit Explode](#what-can-the-object-observer-establish) despite a release comment. Its disappearance could also be silent. A direct actor handler missed some automatic effects and all explicitly activated effects from the other machine. Even a [protected actor could receive a Hit](#what-does-the-addon-receive) and accumulate suppression.

### Decision table

Counts are observations within the matched scenes below. D is the dedicated process, H the HC. Confidence refers to the tested configuration and the existence of a counterexample. These fractions do not estimate rates in live games.

| Signal | D and H delivery | Interpretation and next trial |
| --- | --- | --- |
| [Fired and FiredMan](#crossing-the-hc-location-with-the-listener-location) | Native source 32/32 both. D received 16/16 remote pairs. H received 8/8 near its slot, 0/8 far, even after relocating the slot. | High confidence in a shared blind spot. Reject replacing the relay or summing the two callbacks. |
| [Hearing relay](#relay-and-downstream-state) | Full detail D and H each 32/32. Covered all eight native misses. Default no-human comparison 0/8 at both. | High confidence in transport with gates open. Keep the relay and test hearing, emission gates and transport separately. |
| [CommandChanged](#orders-on-a-stable-owner) | 63/63 trials gave an issuer callback on D or H, 0/63 on its counterpart. Includes seven remote stops observed only by the non-owner. | High confidence for these scripted orders. Keep the owner check and member scan. No trial treating the label as movement confirmation. |
| [Local](#what-survives-a-transfer) | In 16 transfers D and H each saw 48 matching unit flags. First of each trio saw stale group locality on both machines. | High confidence here. A bounded trial reconciling group state after transfer is justified. Verify destination and actual movement as well. |
| [KnowsAboutChanged](#knowledge-changes) | Short scripted rises 24/24 owner, 0/24 remote. Split passive 16/16 open receiver, 0/16 screened, independent of which owns the group. | High confidence in failure as a complete contact feed. Trial a deferred owner recheck only as an additional hint. Preserve loss and personal sight checks. |
| [UnitKilled](#delivery-and-decision-for-group-loss) | D-owned groups 38/38 on D, 0/38 on H. H-owned groups 38/38 on H, 0/38 on D. | High confidence for administrative losses. Trial bookkeeping only. Keep the individual danger path. |
| [AmmoExplodedNear](#counts-across-effect-comparisons) | Automatic remote effect on a local actor, D 32/32 and H 16/32. Explicit activation 0/25 each. | High confidence in incomplete coverage. Reject replacing the relay. Compare with the existing Hit and danger paths before any new response. |
| [Object callbacks](#what-can-the-object-observer-establish) | Native automatic tracked remote objects gave Explode on D 10/10 and H 4/10, Deleted on D 10/10 and H 0/10. | High confidence that Explode can occur remotely and disappearance can be silent. Keep fallback coverage under test. |

## Decision and prior evidence

Can an AI owner observe the same engine event directly wherever the originating actor lives? Alternatives include source-local delivery, delivery to both machines, event-specific filtering and delivery tied to distance or replication. A working relay can mask missing callbacks. A failed stimulus, absent handler or a failed locality transfer can masquerade as missing delivery.

- The [hearing test](../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf) produces real simulation events and checks alertness in both directions. The [release handlers](../../addons/main/lib/event_handlers.sqf) send `bcombat_gunshot` through CBA under owner, eligibility, detail and per-source time gates. [Class and CBA handlers](../../addons/main/XEH_postInit.sqf) are installed on both machines. A listener can receive the relay without ever seeing a remote native callback. The [earlier multiplayer result](../refactor_roadmap.md) records HC-origin delivery to the server at 300 and 600 m. It leaves the other receiving direction and long distances open. The [older proposal](../checkpoint_roadmap_2026_12.md) speculates that native callbacks could remove the relay.
- [Stop ownership](../command_ownership.md) already has dedicated-only evidence of a group `CommandChanged` without a member identifier. [Movement traces](movement_semantics.md) show that two distinct orders can expose the same command. [Engine knowledge](engine_knowledge.md) shows that fields need not change together. Test which information is actually available in a callback before proposing it as a trigger.

Begin with paired Fired and FiredMan observations. Reverse ownership, vary the distance to the AI listener and to the HC slot independently, then compare with a passive tap on the existing relay. Stop per family with an owner-by-receiver matrix, counterexamples and the case for or against a further trial. No changes to the relay, FSM or production listeners. Neither process represents a hosted server or human client.

**Documentation leads only.** Bohemia lists [UnitKilled as a group event in 2.18](https://dev.arma3.com/post/spotrep-00115) and [AmmoExplodedNear as an entity event in 2.22](https://dev.arma3.com/post/spotrep-00120). Indexed excerpts of the [event reference](https://community.bistudio.com/wiki/Arma_3%3A_Event_Handlers) give candidate signatures and warn that remote [FiredMan](https://community.bistudio.com/wiki/Arma_3%3A_Event_Handlers#FiredMan) delivery can depend on the camera. Direct page retrieval was unavailable. Treat those as hypotheses. An HC slot, a local AI and a rendering camera are distinct. These tests do not establish a camera threshold.

## Measurement contract

[One isolated mission](probes/README.md) per invocation. Arma 3 2.22.154089 Linux x64 dedicated and one genuine HC on the same host and loopback. Regular, VR at noon, no interfaces or people. One worker, including both processes. Other jobs active. Native has neither CBA nor bCombat on either peer. Normal uses CBA 3.20.0.261124 and v1.25 with the release defaults. Detail changes degradation distance to −1 locally on both peers for the mission. The boot records include product and addon state. The connection is essential. A solo dedicated server cannot answer this question.

The [stock VR mission](../../tools/test_harness/bcombat_test.VR/mission.sqm) includes a non-playable west actor at [1012, 1012]. A loaded pilot produced seven unrelated emissions observed on both peers from net ID `2:6`. The harness passed but the identity check rejected the entire run. The next mission's inventory identified `2:6` at that location. The retained probe inventories the starting roster and deletes only ordinary local non-player fixture soldiers at these marks before any stimuli. It checks that no other actor remains. It still rejects another emitter. The original native pilot and first native grid preceded this check. Keep them as exploratory support. The controlled comparisons below use the isolated version.

- [The coordinator](probes/events/probe.sqf) waits for HC ownership and addresses each request to an explicit machine. It requires a response carrying that machine's identity and the same request number. The transfer must succeed before observations are admitted. Each peer resolves the network identities and checks actual locality. An attachment row on each machine lists the installed handlers. They are detached before deletion.
- [Each peer](probes/events/node.sqf) keeps its own memory journal with machine, monotonic sequence number, pair, trial, event kind, simulation time, frame number, machine uptime and payload. The peer returns a batch on request. RPT timestamps are therefore flush times. [Validation](probes/events/journal.py) checks both boot records, contiguous sequences, final row counts, acknowledgements and local time order. A quiet receiver is meaningful only after that verification.
- Clock observations from the client are bracketed by server request and reply. Frame counters and uptimes are process-specific. Simulation clocks are sampled separately. No cross-machine subtraction or one-way latency claim is required to match observations. Local event order and callback state are reported within one journal. A worker's scheduling and network properties here cannot stand in for human client timing.

### Host change after the command experiments

Research checkout `ee2aa5c`, clean runtime and harness against `527e4d9`. The new Linux host reports a Ryzen 7 9800X3D under a Microsoft hypervisor, 16 logical CPUs and 31.3 GiB of RAM. At calibration there were no running Docker containers. The scheduler reported a live limit of 18 processes and capacity for 17. Use one worker, two processes for HC. Docker 29.10.1, existing image ID beginning `951fb164243d`, `bcombat_arma3_test` confirmed mounted read-only. HEMTT 1.22.0 check and build and the harness self-test passed. The stock RPT confirms the previous Arma, CBA and addon versions. Do not pool host timings.

The first fresh `suite -k test_hc_locality --hc --timeout 180` connected and transferred both cover actors but failed the hop setup on the server with `actual=busy animation`. The [hop guard](../../addons/main/lib/hop.sqf) admits animation prefixes `amov` and `aidl` here. The RPT lacks the actual animation. An unchanged fresh repeat passed 1/1, including the hop transfer. Both had zero harness script errors or warnings. Keep the first failure separate. The stock startup logs include the harness-allowlisted Linux pre-init content message, animation config warnings and offline Steam and ifconfig diagnostics. The stock HC also logs invalid initial pitch for the virtual slot and Type_120 updates ignored because an object is already local during transfer. These occurred in the calibration logs and require independent checks of actual actor locality. Check new logs against this background. Treat different message types and missing objects separately.

## Paired Fired and FiredMan notifications

[Scene](probes/events/paired.sqf) and [per-machine code](probes/events/notifications.sqf). One AI source, one listener owned by the opposite machine, then the roles reverse with fresh actors. The HC owns one group after a real server transfer. The server owns the other. Install both object handlers directly **on the same source replica** on each peer after the transfer. These are independent of the class handler and CBA. In loaded arms a separate passive subscription counts the existing `bcombat_gunshot` bus on both machines. The relocated arm changes only the initial HC logic position to [7050, 5200] inside the generated mission PBO and rechecks its coordinates. The world positions of source and listener stay fixed. No synthetic callback or manual relay. Compare pre- and post-event listener state separately on its owner.

The near and far sites are [1050, 1200] and [7100, 5400] in VR XY. HC1 is at [1000, 1000]. The paired AI listener is 120 or 1600 m north of the source. This crosses the slot distance with the source-to-listener distance. The pilot uses only the near site with a 120 m separation. Each measured pair is alone after the roster check. The actors cannot move, face away from one another and have no autonomous target selection. The stock game stimulus is the one used by the MP hearing fixture. Check for a single count decrement on the source owner, independent of EH receipt. A locally recorded ordinal associates a live event object across paired notifications in that process only. Compare argument types, localities, sequence order, frame, registration order, receipt on the other peer and relay count separately.

A quiet pre-period precedes the first trial. The server marks the trial on both peers before the owner acts. After observing the source's state change, wait the requested window and read back both actors. One extra quiet second follows the last marked trial. Events recorded outside the numbered windows are reported as unexpected. A missing notification is bounded by this observation period. Negative checks concern the handler attached to the source replica, without inferring that another object event would also be absent.

**Exploratory pilot.** Two stimuli, one per owner. Each decremented the source count by one. Both native handlers ran once locally and once remotely per stimulus (four deliveries per handler including both owners). They agreed on the event object within each peer. FiredMan preceded Fired in the same local frame. The first trial used owner 2 and HC 4. Across 20 acknowledgements, even assuming identical rates the common interval for server uptime minus HC uptime was 3.993–4.027 s. Server time at the first callback read 8.862 s and HC simulation time read 8.749 s. That ordering alone would give a nonsensical negative transit time. The two processes also had different uptimes and frame numbers.

The first native grid had 16/16 source events. The HC missed four server-origin events at the distant site, including both with a listener 120 m away. Both handlers ran for the other twelve remote events. The full-detail pilot with unrelated traffic was excluded as described above.

### Crossing the HC location with the listener location

The two isolated native runs used both ownership directions at both sites and both listener distances. Each cell had two stimuli per fresh pair. Reverse changed site order, ownership order and registration order. Relocated changed the virtual HC slot in the disposable mission at startup. The original south-west site went from 206.15 m to 7211.1 m from the HC, and the north-east site went from 7521.3 m to 206.15 m. `positionCameraToWorld [0,0,0]` on the HC followed its slot in XY. The dedicated process returned [4096,4096,20] in both. Slot and reported HC camera positions are confounded. This comparison tests dependency on peer location without requiring a rendered camera.

For all 32 native stimuli at source there was exactly one callback of each kind. At the other machine the following counts are **paired notifications / valid stimuli**. Both callbacks or neither occurred. Counts include the two independent missions. Within each cell, two observations share the same pair per mission.

| Receiver of a remote source | Distance from source to HC slot | AI listener 120 m away | AI listener 1600 m away |
| --- | --- | ---: | ---: |
| HC | 206 m | 4/4 | 4/4 |
| HC | 7211 or 7521 m | 0/4 | 0/4 |
| Dedicated | 206 m | 4/4 | 4/4 |
| Dedicated | 7211 or 7521 m | 4/4 | 4/4 |

The misses followed the relocated HC. A nearby AI owned by the HC did not suffice to deliver these events to that machine. Conversely, remote events reached the dedicated process even when the HC was far away. No evidence here determines a cut-off distance or shows which internal interest mechanism is responsible.

**Event identity.** In all 56 native pairs of callbacks (32 at source, 24 remote), FiredMan came first in the journal and Fired followed in the same frame on the same live object by local comparison. Argument types were object, five strings and two objects. The last slot was null for FiredMan and the source actor for Fired. The seventh element tested local even on the remote recipient. This is a counterexample to using event-object locality as a proxy for the originating actor. Counting both event types would double-count these observations. No cross-machine identity of the event object is implied.

On remote deliveries the source count was already decremented in the callback. In missed cases the remote copy still showed its initial count after both stimuli and the closing quiet period. A remote count read would not have recovered these missing events.

### Relay and downstream state

Repeat at full detail in the original grid and relocated slot. All 32 source attempts had the expected single change and both local events. The native remote pattern was identical to the table in these two additional missions. The CBA event had four arguments (object, array, scalar, scalar). Each stimulus produced one local and one remote receipt, including **8/8** where the HC got neither native notification. There were no other emissions after the roster check.

All 16 listeners started without the mod's per-listener event window or an alert source. After the first stimulus, **8/8** at 120 m had the window and named gunfire, including both pairs where the HC missed the native events. **0/8** at 1600 m had the window. Each listener contributes once to this comparison. Transport delivery, application of the event and alert accumulation need separate measurements.

The journals also rule out relying on a universal arrival order. On each originating peer, the observer saw FiredMan, relay, Fired. For the eight remote server-origin events with all three deliveries, the HC saw relay first. For all sixteen remote HC-origin events the dedicated receiver saw relay last. The other eight yielded only the relay at the receiver. These are local callback orders observed with the installed registrations. Neither scheduling guarantees nor a network latency can be inferred.

**Gate controls.** With default degradation 1250 m, no human players and hearing enabled, both peers read the source detail predicate as false before and after the events. There were 8/8 source changes, six remote native pairs, no bus receipts and no new listener windows. At full detail, the separate cadence case at the north-east site produced four changes per actor. Server-local callback times relative to the first were 0, 0.430, 0.901 and 1.331 s. HC-local times were 0, 0.484, 0.967 and 1.447 s. Each source emitted only for the first and fourth and both peers received those four emissions. This fits the scripted greater-than-one-second gate. Count all eight at the source. Treat four relay receipts per machine as expected here, without inferring network loss.

**Verdict for hearing.** High confidence that replacing the relay with either of these two direct handlers alone would lose events available to bCombat on this HC. Combining them still misses exactly the same stimuli. Keep the relay. A different mechanism would need positive evidence in the missing cells, preserved detail and cadence semantics, attribution and no duplicates on peers receiving both. No coverage claim for another asset class, player-originated events, direct server-only mods, remote control, reconnect, JIP, hosted games or a human client.

## Command changes during orders and transfer

**Question.** Does a command change identify an affected unit, carry to another peer, or persist on a group after locality changes? Is state already readable on the issuer during a replacement? Compare repeated STOP, two successive MOVE orders with different points, another member's change and a remote issue. The [current ownership callback](../../addons/main/lib/owner.sqf) scans local members because the prior event signature lacked the soldier. An event on the issuing machine and an observer knowing the changed member's identity are separate requirements.

[Scene](probes/events/orders.sqf) and [observers](probes/events/commands.sqf). One leader and two members on level VR, AWARE by default, BLUE, firing locked and speed held at zero to keep trips from finishing during observation. Issue two stops on member 1, then one on member 2, two different moves on 1, a stop on 1 from the non-owner, local stops on 1 and 2, then both stops in one frame. No commands inside callbacks. The observer records the group event's argument types, group identity, locality, command argument and every member's command, ready bit and expected destination inside the event. It also records immediate read-back within the same unscheduled block, subsequent frame changes and both peers' state at the end of the window.

The assigned-owner comparison uses one new group per owner and installs both registrations after assignment. The transfer comparison keeps the group's original registrations as ownership goes server → HC → server. Check all three members' network IDs and locality on both peers after each transfer. Repeat the same orders on each new owner. A transfer may reset state, so use observed starting values.

### Orders on a stable owner

Three missions. Native fresh groups with a minimum one-second window, native round trip with one second per order, then normal v1.25 fresh groups with 2.5 s. The seven ownership epochs provide 63 marked trials, including seven trials with two commands. There are five distinct groups. The three epochs on one group are repeated observations. Each receiver count is **trials with an event / observed trials**, followed by the raw event count in parentheses.

| Owner | Issuer | Dedicated receiver | HC receiver |
| --- | --- | ---: | ---: |
| Dedicated | Dedicated | 32/32 (65) | 0/32 (0) |
| HC | HC | 0/24 (0) | 24/24 (49) |
| Dedicated | HC | 0/4 (0) | 4/4 (5) |
| HC | Dedicated | 3/3 (4) | 0/3 (0) |

All **123** callbacks had the expected group and exactly one further argument, a string. No callbacks outside the marked trials. In all 63 trials the issuer saw the requested label immediately on returning from the command block. For the 56 single commands, 17 had just a next-frame STOP, 25 a synchronous NO CMD followed by STOP and 14 a synchronous NO CMD followed by MOVE. The member read empty inside NO CMD. The second notification arrived one local frame after issue. Both destinations read back correctly on the owner for all seven successive MOVE pairs. Reissuing an identical STOP also caused both edges. Observing a final label once per frame can lose a replacement.

Each double stop gave two synchronous NO CMD callbacks in which the affected member alone of the two read empty. In both next-frame STOP callbacks **both members** read STOP. The event argument identified neither member. Waiting for the new command loses that distinction. These tests support immediate inspection of eligible local members as in the existing handler. They give no evidence that an order is safe to issue from the handler.

**Non-owner control.** In all seven cases a machine issuing `doStop` on a remote member saw STOP and a callback there while the owning machine still read MOVE and got no callback. Locality of the group inside each of those nine callbacks was false. Two reissues on a replica already showing STOP also produced NO CMD. This narrows the [earlier negative observation](../command_ownership.md) to the actual owner. A remote issuer can see a command change on its copy. Do not treat that callback as confirmation of an order on the owner. These were script commands, with no human group leader.

The group handlers originally installed once per peer still observed all later orders issued on that peer over both changes of ownership. The round trip produced twelve unit Local callbacks, three per peer per change. The event's new flag agreed with the unit locality in all twelve. In the first callback of each trio the group's locality still read the opposite on that machine. There were no group command notifications during those two transfers. This alone cannot establish that every installed subscription survives every transfer.

### What survives a transfer

A separate native comparison interrupted two genuine MOVE orders with a transfer. Fresh server group going to the HC and a different HC group coming to the server. The latter began life on the server and was assigned to the HC before the trial. Two members, two destinations. Both actors held at zero forced speed, with the same setup as above. After both local commands, the **future** owner either issued a remote STOP on one member or did nothing in an otherwise identical request. Repeat with the other member selected. Keep original registrations. Require agreement on group, IDs, ownership and the speed hold before sampling, then release both members on the new owner to normal speed. No new destination or follow command. Capture state on both peers after assignment, again after a hold, then eight seconds after release.

In the three two-second native conditions there were six transfers and twelve orders. **12/12** before transfer read MOVE and LEADER PLANNED with the requested destination on their current owner. Every command callback occurred at its issuer. No group callback accompanied the transfer or the following release. The new owner already read the following at the first held sample, about one second after settling, and retained the same command at the final check.

| Member before transfer | New owner | Sampled command | Destination and outcome eight seconds after release |
| --- | --- | --- | --- |
| Remote STOP | HC | STOP in 2/2 | DoNotPlan, old goal XY still present, 0.50 and 0.46 m from old goal |
| Remote STOP | Dedicated | STOP in 2/2 | DoNotPlan, old goal XY still present, no displacement to recorded precision |
| Other member in those groups | Both | Empty in 4/4 | Formation state, moved farther from original order |
| Neither received remote STOP | Both | Empty in 4/4 | Formation state, moved farther from original order |

The experiment separates loss of a command from loss of all movement consequences of a plan. The selected member saw STOP on the replica **before** transfer and still read STOP on becoming local. None of the other members reacquired MOVE. The no-STOP controls alone would have missed the unusual movement of the member displaying STOP.

**Is this a position correction?** Repeat with a 3.5 s pre-transfer window in native, and a two-second window on member 2 with normal v1.25. On releasing speed, sample actual position, speed, command and planning mode on the new owner approximately every 0.25 s for eight seconds. Both HC acquisitions traced continuous travel toward the superseded point. In native, relative to the first released sample, XY progressed from [3400, 3200.01] through [3393.56, 3209.74] at 4.18 s to [3385.95, 3220.50] at 7.32 s. Maximum displacement between consecutive samples 1.87 m. In normal the maximum was 1.91 m. The HC reported absolute speed over 1 km/h in 24/32 native and 21/32 normal samples, with STOP in **every** such sample. Neither server acquisition moved in either repeat (0/33 above that threshold each). These checks argue against a single large position correction.

**Challenge to the apparent direction effect.** In the original set-up the server created both groups and first set forced speed to zero, including before assignment to the HC. Before the return trip its remote copy still read zero. The HC's remote copy in the opposite arm read −1. Two separate controls gave counterexamples to treating transfer direction as the cause. A third changed only the pre-transfer speed setting on the remote replica.

- `transferNeutral` left the group destined for initial HC assignment uncapped on creation. Both future owners read −1 on the selected replica. Both later moved under STOP. One server-bound member had repositioned before the trial, increasing initial goal distance to 27.64 m from 24.41 m. It moved 24.70 m in eight seconds and ended 3.33 m from the original goal. This change alone confounds speed history with initial geometry.
- `transferSwapped` kept all initial speed settings but reversed the order of the two directions, swapping their sites too. Both new owners moved under STOP and finished within 0.5 m of the old goal. The new server owner had 25/33 moving samples. This is also a counterexample to predicting motion from the old speed setting alone.
- `transferCap` reversed the future owner's local forced-speed reading (−1 to 0 on the HC, 0 to −1 on the dedicated process) just before its remote STOP. The actual owner still read 0 at the same starting points and the original outcomes returned. The HC moved 24.86 m. The server member held position. A setting on a remote copy also needs independent verification on the owner.

**Pooled checks, including the two outlying conditions.** Across eight missions, 16 transfers and 32 members that had MOVE and the matching plan before transfer, none still read MOVE at the first held check. There were 32 MOVE callbacks and 14 STOP callbacks, each on its issuer, zero associated with the actual transfer or release. All 14 remote stops were still visible on the newly local subject. Nine of these later moved over 1 m (seven of seven HC acquisitions, two of seven dedicated acquisitions). The other 18 members read empty. These counts are for this mixture of deliberate variations. They are unsuitable as rates for ordinary missions. Of 96 individual Local callbacks the first of each of the 32 trios had the group still reading the old locality. The other two matched the unit. In all, the unit flag itself matched local state.

**Verdict for commands.** Keep a local, state-aware group observer as a useful order-replacement signal. A non-owner callback, a command label alone or silence across a transfer cannot attest to the current owner's plan. Reconcile group state after locality settles. A future migration test should also check actual activity after releasing a hold. This fixture intentionally issues an order to a remote copy and temporarily holds speed. It cannot establish the mechanism by which motion resumed, the ordinary frequency of such mismatches or the treatment of native human commands.

## Knowledge changes

**Question.** Could the owner use `KnowsAboutChanged` to refresh one observer's perceived situation, or even replace periodic checks? Plausible streams include a group-level aggregate, individual sight acquisitions, book-keeping events and updates delivered to multiple copies. The [separate knowledge study](engine_knowledge.md) found that group knowledge and even a unit flag can coexist with no personal sight timestamp. An event must be compared against each observable, including a screened groupmate.

[Scene](probes/events/contacts.sqf) and [observers](probes/events/knowledge.sqf). Create two stationary peers in one group 18 m apart, both screened, one stationary subject 34 m north of the midpoint. Confirm unknown state first. The subject stays on the server except for the HC subject control. Change group owner and independently exercise two stimuli, one per fresh group. In the first the **owner** asks for reveal levels 0.5, 1, 4, 4 and 1 through one member, then `forgetTarget` on the group. Keep the screens. Wait at least 0.8 s per request. In the second remove only the first observer's screen, with no scripted cue. The reverse case swaps the two observers and the order and location of all four comparisons. Check three independent VIEW rays per observer at each marked read and in a closing quiet window. Reads from a replica are kept separate from the owner's geometry.

Both peers attach to the same group after assignment. Capture types, group and target match, numeric arguments and both observers' knowledge **within** the callback. Compare synchronous read-back, an independent changed-state sampler with a minimum 40 ms between frames, and the later per-trial checks. Record `knowsAbout`, group and unit flags, whether personal sight time is nonnegative and membership in the enemy list within 500 m. Keep unrelated target notifications separate. Clocks are local. Scripted event position in the journal relative to request and result is more precise than elapsed simulation time.

**Rejected pilot.** The server-owned pair of groups passed the controls. Both HC-owned groups already had subject knowledge on their owner at baseline. One had a direct, fully open sightline behind what should have been the second screen. In the other, all rays were blocked by the check but a personal timestamp already existed. A geometry snapshot alone cannot exclude a prior sighting. Exclude that four-group mission from the matrix. The retained probe positions both observers and reasserts their movement restriction on the actual owner before spawning the subject. It adds distance from the intended mark to every check. The owner must remain within 0.5 m.

One subsequent trial had an SQF error in the new position logger. An `apply` expression tried to use an undefined `_forEachIndex`. Discard that mission entirely. The corrected logger selects explicit indices 0 and 1.

**New-host calibration.** The corrected handoff fixture at `ee2aa5c` passed. Both journals had 85 rows, with 63 HC replies. All 28 receiver rows passed. All pre-cue states had two zero scalars, all flags false and no list entry, including the changed-state samples before the baseline checks. All six rays were zero while screened and the three intended rays were one at both exposed checks. Maximum offset on either peer 0.0021 m. The first reversed mission at the same ref passed the harness but failed the fixture. The exposed HC subordinate was already 0.715 m off its mark at baseline, confirmed on both peers through the last sample. Exclude all four groups. The revised fixture allows movement to settle after assignment, repeats placement and verifies the MOVE lock and a <0.5 m offset before the subject is created. The reader now checks remote positions too. In the revised reverse mission the first placement of the HC scripted recipient left a 0.715 m offset, the second placement reduced it to zero before any subject existed, and all 28 rows passed.

### Short-window comparison

Four accepted missions, `contacts` and `contactsReverse` in native and normal. One leader and one subordinate as the addressed observer per mode, owner and stimulus type. Eight scripted and eight passive groups. All 112 receiver rows passed, maximum position offset 0.0021 m in 176 paired checks. Both observers started at 0 with no flags, sightings or list entries in all baseline checks and pre-cue samples. All 40 callbacks had the matching group, subject, locality and signature GROUP, OBJECT, SCALAR, SCALAR as in the [event reference](https://community.bistudio.com/wiki/Arma_3%3A_Event_Handlers#KnowsAboutChanged). Zero unrelated or out-of-window events. Same counts in both addon conditions. Each cell counts trials with callbacks over marked trials, exactly one per positive cell observation.

| Group owner | Input | Dedicated receiver | HC receiver |
| --- | --- | ---: | ---: |
| Dedicated | Three rising reveals | 12/12 | 0/12 |
| HC | Three rising reveals | 0/12 | 12/12 |
| Either | Repeat 4, request 1 at 4 | 0/16 | 0/16 |
| Either | Explicit forget | 0/8 | 0/8 |
| Dedicated | Open sight | 4/4 | 4/4 |
| HC | Open sight | 4/4 | 4/4 |

**Scripted.** In all 24 increases the owning process logged request, callback, result in that order in one frame. Both observers still showed the previous value in the callback. All first callbacks had old arguments around 0.000112 despite reads of 0. The later arguments were [1, 0.5] and [4, 1]. On returning from the first reveal both members already read 0.5 with both flags but neither listed the subject. Both listed it by the marked check. Neither acquired a personal sight time. Neither the repeat nor the lower request reduced 4 or generated another event. In all eight groups explicit forgetting took both observers to 0 with both flags false on return. List membership persisted through the closing check 1.88–1.96 s later. The remote replicas stayed at zero with empty lists and no callbacks throughout. Owners held 4 for only 2.66–2.88 s before forgetting.

**Passive.** In all 16 callbacks the new argument read 4, both observers' knowledge read 0, neither sight time was nonnegative and neither observer listed the subject. An immediate target-list filter of the kind suggested in the [old proposal](../checkpoint_roadmap_2026_12.md) would have discarded every acquisition. On the group owner the first changed sample had both listings and just the exposed member's sight time 0.014–0.060 s after the event. Both got knowledge 4 and the group flag at +1.489–1.532 s. The screened member's second flag followed at +3.692–5.001 s from the event. The remote process also showed this sequence, with first listing at +0.005–0.040 s and knowledge 4 at +1.027–1.511 s from **its own** callback. Remote event times spanned +3.137–6.056 s from that process's mark. Neither correct remote identity nor a later timestamp establishes what carried the event between peers.

**HC subject control.** Assign the subject's group to the HC while still screened. Require unit and group locality on the HC before placing the subject and reasserting its locks there. This adds setup time. The server measured 8.859–8.944 s for each whole subject request and reply, including waiting for the transfer and a 0.5 s settling period. Neither this duration nor the earlier assignment of observers measures one-way replication. Test both observer group owners in native `contactsHC` and normal `contactsHCReverse`. All 56 receiver rows passed. Both peers confirmed subject locality and zero measured subject offset in all 88 checks.

The four scripted groups gave 12/12 increases in the owner's call, 0/12 on its counterpart, no other events and no positive reads on their counterparts. All four passive groups gave a callback on both machines with the same 0, no flags, sight or listing in both members' reads. One frame later on all eight receivers the exposed member had sight history, both listed the subject and neither had a positive scalar or knowledge flag. The corresponding pattern thus survived a change in which peer owned the subject.

### Longer holds and forgetting

Repeat with a minimum 15 s before repeating the first 4, and another 15 s after `forgetTarget`. One native leader run and one reversed normal subordinate run. Four fresh scripted groups and four passive controls, all valid. The maximum interval between independent polls was 0.0611 s or less. The first frame check runs separately from these polls.

All 12 rising scripted requests again fired once inside the owner's call, with no event for any repeat, lower request or explicit loss. The owners held 4 for 16.920–17.056 s before forgetting. Both members still listed the subject 16.12–16.17 s after loss. All four replicas remained at their unknown baseline through the final check, spanning 34.92–35.19 s from baseline. No delayed notification or sampled positive read in this window. The unscripted controls gave one event on each peer in every group.

In 4/4 first scripted boosts the owner read 0.5, both flags, no personal sight and no listing at return. A frame later both server-owned groups still lacked a list entry while both HC-owned groups listed it. The actual frame intervals here differ substantially. No general machine distinction follows. In the eight passive callbacks the first later frame gave the sight and list pattern below, still with knowledge 0. Waiting one frame helps with some reads but does not establish a coherent state for all cues.

The [previous retention study](engine_knowledge.md#native-retention) placed the flag loss after one screened intervention near 110 s. Its much longer time for actual sight has a different origin. The following tests concern only scripted knowledge behind screens.

**Native expiry.** `contactsExpiry` held the first 4 for at least 125 s before another request. One mission, two fresh screened groups, one per owner. After the first 0.5, 1 and 4 had each generated a callback, both flags and the reported scalar dropped without an event. The first zero sample was +108.237 s on the dedicated owner and +108.111 s on the HC from the first 4. Measured from the **initial 0.5** these were +110.018 and +110.008 s. These are two examples, not an expiry rule. Maximum poll gap 0.062 s. The entry stayed listed. At +125.081 and +125.182 s from the first 4, respectively, another reveal to 4 read 0 before and 4 immediately after on both observers, with **no callback in either group**. The dedicated journal had request 34 and result 35 in frame 124612, and the HC journal had 61 and 62 in frame 14676. No intervening event. Neither counterpart observed positive knowledge over 144.91–145.19 s of checks.

**Is the subscription still alive?** In a fresh normal mission (`contactsDecay`), issue 0.5 and 1, wait at least 125 s, then request 1 again followed by 4. A further explicit forget, 1, 4 and forget completes the sequence on the same group. Both owners lost the flags and read 0 about 110 s from the initial 0.5 (+110.035 dedicated, +110.033 HC). Both silently returned to 1 on the new 1 request. The subsequent increase to 4 produced [4, 1] on both, excluding a dead handler as a sufficient explanation. After explicit forgetting, both got callbacks even for the first 1. No such changes or notifications on either replica.

**What happens if the second cue comes later?** Keep the normal sequence and the 125 s wait after the second boost. Move that boost from about one second to a minute after the first. Then change it to a repeat of 0.5 or omit the command but still mark the trial. In the latter two cases ask for 0.5 again after the long wait. All four runs use normal v1.25. Read within each owner's own journal. The table gives seconds from the initial 0.5 request to the second request or mark, then to the first changed sample with both observers back at 0. The last column takes the difference on each process. Each row is one owner in one mission, with both owners in a mission sharing the same world.

| Mission | Owner | Second cue | Time of cue | First 0 | Time since cue |
| --- | --- | --- | ---: | ---: | ---: |
| contactsDecay | Dedicated | Raise to 1 | 0.900 | 110.035 | 109.135 |
| contactsDecay | HC | Raise to 1 | 0.969 | 110.033 | 109.064 |
| contactsLate | Dedicated | Raise to 1 | 60.081 | 150.709 | 90.628 |
| contactsLate | HC | Raise to 1 | 60.176 | 150.810 | 90.634 |
| contactsRepeat | Dedicated | Repeat 0.5 | 60.120 | 150.725 | 90.605 |
| contactsRepeat | HC | Repeat 0.5 | 60.136 | 150.782 | 90.646 |
| contactsWait | Dedicated | Mark alone | 60.040 | 110.011 | 49.971 |
| contactsWait | HC | Mark alone | 60.081 | 110.014 | 49.933 |

Both delayed increases still gave [1, 0.5] with the old value readable in the callback. Both losses and both subsequent returns to 1 were silent. Both raises to 4 after that fired. The offset from initial contact changed by about 41 s when the second cue moved by about 59 s. Neither a fixed lifetime from initial contact nor a fixed lifetime from the last increase describes both missions.

**Silent refresh.** At one minute the equal-level command generated no callback and no change to either observer's immediate read. Yet the first zero reading moved about 40.7 s later than in the quiet control. Maximum poll gap 0.0611 s. In both conditions asking for 0.5 after expiry raised both members from 0 to 0.5 silently, followed by [4, 0.5] on the next increase. The counterpart stayed at baseline in every sampled read. A callback timestamp cannot date the last effective intervention in these scenes.

**Native repeat in reverse run order.** Two more fresh missions without either addon, now waiting at least 110 s from the second mark. The quiet control lost knowledge at +110.031 and +110.006 s from first contact on the dedicated owner and HC respectively. Repeat 0.5 at +60.120 and +60.173 s and the corresponding first zero samples were at +150.753 and +150.796 s. Both repeats were silent. All four returns to 0.5 after expiry were also silent, then 4 fired in each case. The difference in timing survives removal of both addons. The measurements do not identify an engine formula, a lifetime for passive sight or a threshold for other inputs.

**Explicit reset.** Native `contactsReset` and normal `contactsResetReverse`, four fresh screened groups, used 0.5, 1, forget, 1, forget, 0.5, 1, 4, forget, 4, forget, 1, 4. Sixteen explicit losses gave zero callbacks. All sixteen subsequent first boosts gave one synchronous owner callback each. Eight asked for exactly the previous level and eight for a lower one. All these old arguments were about 0.000112. Both members were still listed with knowledge 0, no flags and no sight just before the boosts, just as after natural expiry. The same observable combination can precede different callback behaviour. These probes do not identify the underlying storage or reset algorithm.

### Whose sighting is it?

Identical geometry on both peers cannot separate replication from perception on a remote copy. In `contactsSplit` place a second concrete screen 4 m forward on **only one process** with `createVehicleLocal` before the subject exists. Remove the original global screen. Cross which peer has a view with who owns the group. Test both owners with a screened owner and then a screened replica. Use a fresh group in each cell. Reverse observer role, sites and order in `contactsSplitReverse`. Keep the companion screened everywhere. Check all three rays at each baseline, after twelve seconds and one second later, plus during every callback and on the first strictly later frame. Separate the measurements by journal.

Two fresh native missions plus normal `contactsSplit`, 12/12 groups valid. All open rays were 1, all screened rays 0. Only the peer with the open view logged a callback and subsequent personal sight. **In all six owner-blocked cases the non-owner observed a sighting, reached 4 and listed the subject while the owner remained completely unknown.** In all six replica-blocked cases the owner alone acquired. The group, subject and event signature matched throughout. No callbacks outside the trials. A non-owner can acquire independently of a corresponding owner callback, even with a nonnegative sight timestamp. This is a deliberate experiment with mismatched scene geometry. It establishes that observations can disagree and makes no estimate of how often they do so in ordinary network play.

In all twelve passive callbacks, both members still read 0, no flags, sight or listing. Exactly **one local frame later**, both listed the subject and only the exposed member had a sight time. Still 0 and both knowledge flags false on both members. At the first changed sample with positive knowledge both read 4, and only the exposed member had the second flag. Observe the first later frame and the later positive flag separately.

**Polling control.** Keep the baseline checks and registrations. Stop sampling at the exposure mark, verify a constant poll counter through both subsequent checks and log the callback arguments alone without querying knowledge, sight or rays inside the event or on the next frame. In this separate native mission all four groups passed. All four events occurred on the open process, 7.069–9.017 s before its first later inspection. That process had 4 and a personal sight time by inspection. Its screened counterpart had no event and no observed knowledge. This challenges a polling-induced effect. The initial queries, event registration and scene differ from an uninstrumented game.

Across these four missions the 16 groups give this delivery matrix. Each pair of cells shares a group. The designated observer and the companion are members of the same group on both machines.

| Group owner | Process with open view | Dedicated callbacks | HC callbacks |
| --- | --- | ---: | ---: |
| Dedicated | Dedicated | 4/4 | 0/4 |
| Dedicated | HC | 0/4 | 4/4 |
| HC | Dedicated | 4/4 | 0/4 |
| HC | HC | 0/4 | 4/4 |

### A new personal sighting of a known subject

`contactsFollow` and normal `contactsFollowReverse` keep the designated member screened. First give that member a scripted 4 or let only its companion see the subject. Wait twelve seconds. Check who has sight history. Then open the designated member's view for twelve seconds, leaving the other view unchanged. The two missions reverse rank and owner order. Eight fresh groups, one per starting source, rank and owner combination. All controls passed.

| Source before opening | Owner when the designated observer first gained a sight time | Remote copy over the same second stage |
| --- | --- | --- |
| Scripted 4 | 4/4 newly sighted, 0/4 callbacks | 4/4 newly sighted, 4/4 callbacks. These replicas still read 0 before opening. |
| Companion already sees | 4/4 newly sighted, 0/4 callbacks | 4/4 newly sighted, 0/4 callbacks. Each already read 4 before opening. |

The owner initially read 4 with both flags, list membership and **no** sight time for this member in all eight. The first nonnegative personal time appeared 0.121–5.058 s after the second local mark. This bracket includes setup messaging and observing cadence. Both sight histories became positive in the companion-first groups. The change was silent despite a verified live registration on each group. Refreshing local contacts solely on group callbacks can miss a change that matters to the [danger contact check](../../addons/main/lib/fsm.sqf). In the scripted groups that second stage even gave a non-owner callback with none on the owner, despite both peers having the same open geometry.

**Challenge the apparent timing difference.** In the 12 s missions the first owner sample with personal sight after the second mark was +4.957–5.058 s for the four dedicated groups and +0.121–0.241 s for the four HC groups. Move both stages to 15 s in one fresh native mission, holding the arrangement of the first native mission fixed. The two dedicated results became +1.909 and +2.068 s. The HC results became +2.238 and +2.216 s. A fixed delay by owner is a poor explanation. A periodic check could give this pattern, but its mechanism is unverified. All four owner acquisitions were again silent. The other peer again had a callback in both scripted groups and neither companion-first group.

### Civilian control

The [reference for targets](https://community.bistudio.com/wiki/targets) describes the first argument as the enemy-only filter. Compare both forms at 500 m. Replace the east subject with a civilian (`C_man_1`, actual side CIV, west friendship 1). Use the same screens and ownership combinations. One native mission, one reversed normal mission. All 56 receiver rows passed. The civilian was already present in `targets [false,500]` for both observers at every baseline, despite all the measured knowledge fields being negative or zero. Baseline absence here applies to the **filtered** list.

- Four screened scripted groups. All 12 increases fired once on the owner, none remotely. The civilian was absent from `targets [true,500]` on both members throughout the rising requests. In four separate passive groups, clear rays gave no positive scalar, sight time or callback on either machine during the 12 s window. These are observation windows, not confirmed passive acquisitions.
- After explicit loss, **4/4 owners subsequently listed the civilian in the filtered list** with scalar 0 and all three flags false. No event announced the transition. Both members changed together. First observed 0.208–2.237 s after the request. In the normal repeat the entry persisted through the last check 13.08–13.13 s after loss. Across all 44 normal checks actual side stayed CIV and friendship stayed 1. The reported side on both owners went from CIV at 4 to UNKNOWN after forgetting. Neither the event nor the list alone established hostility. This particular history uses a mission command. There is no `forgetTarget` issuer in the release addon.

**Was the previous reveal necessary?** Two more missions, both with screens kept up. Native `contactsNeutralForget` issued forget, then 4, then forget. Normal `contactsNeutralWait` inserted twelve quiet seconds before the first forget and ended after 4. Twelve seconds after each forget, at least 0.8 s after the boost. The quiet interval gave no filtered entry. After forgetting before **any** boost, both owners in both missions listed the civilian with scalar 0, both flags false, no sight and reported side UNKNOWN. First appearance 1.617–4.164 s after the request. The four counterparts still had no filtered entry. No change of actual side or friendship. Each subsequent boost generated the callback and identified the side as CIV by the next check. In the normal pair the filtered entry was absent by the final check, some 1.9 s after the boost. Unfiltered membership was already present before every intervention. This is evidence of inconsistent signals under these commands, with no measurement of actual engagement or a change in allegiance.

**Accounting for the contacts cases.** Across 28 accepted missions on this host, 15 native and 13 normal, there were 90 fresh observer groups, 704 marked receiver rows and 1,064 paired state checks. The reader matched all 230 events to a subject and a marked trial. No receiver had more than one such event per trial. The four groups in the misplaced reversed mission and two earlier pilot missions are excluded. These counts describe the mix of controls. Treat the group as shared by its two members and receivers, with timing and environment shared across groups within a mission. Short comparisons began at `ee2aa5c` and `2599709`. The consolidated fixture is at `b983142`. It adds checks to the original short cases, including subject position and the separate next-frame inspection.

**Separate sampler regression.** After the [loss pilot correction](#group-loss), a fresh normal `contacts` mission passed all 28 receiver rows. Six scripted rises produced six owner callbacks. The two passive observations produced four callbacks across the two machines. All ten next-frame reads were exactly one local frame after the event. This repeat is outside the preceding totals.

### Two kinds of unknown

A [loss control](#group-loss) returned a sight time of exactly zero while fully screened. The [earlier knowledge study](engine_knowledge.md#what-the-fields-could-distinguish) had found negative values in every initial read. Check whether a nonnegative value by itself always distinguishes a sight history. In a [separate scene](probes/events/unseen.sqf), place two stationary observers 16 m apart in one group, facing north. Put stationary server-owned subjects 34, 80, 300, 750 and 1500 m north and south of the midpoint. Screen each subject with its own wall before spawning it. Confirm positions within 0.5 m on both peers. [Measure](probes/events/unknown.sqf) both eye and aim rays, two successive reads of the sight time bracketing the list and knowledge queries, the sign test in SQF, list membership with a 2000 m filter, both flags, danger time, error, whether the reported position is the zero vector and the release wrapper's age on loaded owners. Keep the subjects screened at the first three checks, about 2 and 14 s after the first read for checks two and three. Then remove only the +34 screen. Check after twelve seconds and a further quiet second.

The calibration mission was excluded. The engine placed subjects 0.707 m off their marks and additional events had no identified subject. Place explicitly, capture the object class and match all IDs against the exact subjects and ten walls. Reject unknown identities. Neither a negative time field nor absence of notifications from verified walls is a requirement of this new test. Their values are the questions here.

Native `unseen` and normal `unseenReverse`, with order of owners and of subject creation reversed. Four groups, two members and two receivers per group. Both missions passed all 400 reads each. On both peers all three pre-opening checks had blocked rays and no detected subjects. The remaining screens stayed closed. Opening the one screen led to one matching callback per receiver per group. All 32 exposed reads across the two final checks showed a positive personal time, list membership, 4 and both flags.

| Still screened and unlisted | Member reads across both missions | Sight and danger time | Reported error | Reported position |
| --- | ---: | --- | --- | --- |
| First read of the six subjects from 300 to 1500 m, dedicated-owned groups, both peers | 48 | Both 0 | 0 | Zero vector |
| Other screened reads including the same pairs about 2 s later | 720 | Both negative, about −2.14748 million | 1000 | Nonzero |

All 768 screened reads had side UNKNOWN, both flags false and `knowsAbout` 0. The immediate second time read matched the first in every one. The 48 zeros passed the actual `>= 0` comparison. In the normal mission the [release wrapper](../../addons/main/lib/geometry.sqf) returned an age of 51.471 s on all 12 such local reads, equal to mission time, even though the subjects had just been created. The known and position checks in the threat anchor still exclude that state. **Do not read zero alone as proof of personal sight.** This observation does not show that a cause 0 ever reaches the danger handler with that empty record.

**Non-unit events.** Each mission also logged 16 callbacks for `Land_CncWall4_F` in the dedicated-owned group during the first screened interval. The dedicated process matched six of its walls, the HC matched all ten, including those behind the observers. All 32 such events gave [4, 0] with negative subject sight times on both members. The HC-owned groups had no wall event after attachment. The registration is installed after scene creation, so earlier delivery is unobserved. The positive soldier callbacks are counted separately. Event arguments by themselves cannot identify a relevant contact.

**Timing controls.** Initial group assignment takes time. In the native `unseenAged` comparison add nine seconds before placing the dedicated-owned group, leaving the HC group unchanged. At first read on the server, elapsed times from group creation were 14.288 and 13.718 s, respectively. Elapsed times from the start of subject creation were 1.188 and 1.154 s. Both groups gave the ordinary negative times for all 384 screened reads. No wall event in either journal. The positive control passed on both.

In normal `unseenEarly`, cut the requested pause after subject creation from 1 s to 0.05 s. First server inspections at +0.237 and +0.209 s from starting subject creation, in groups then 4.337 and 12.819 s old. Both groups and both peers now gave the empty record on the first read of all six more distant subjects. On the HC copy of the dedicated group, this lasted through the second check about 2 s later. In all, 60 of 384 screened reads, all with blocked rays. The wrapper age on the first owner even read 8.828 s, inside the release's ten-second freshness interval if used alone. The second owner read 49.723 s. For each group the dedicated process logged six wall callbacks and the HC ten. Both members lacked filtered list membership for the event subject in all 32 wall and all four soldier callbacks at the time of the event.

**Normal, original order.** In `unseen` with the release loaded, restore the 1 s wait after subject creation and keep the order of `unseenEarly`. All 400 reads passed. The first inspections on the dedicated process began 1.171 and 1.180 s after starting subject creation, at group ages of 5.275 and 13.724 s. Only the **replica** of the dedicated group gave empty records, on the first inspection of the six more distant subjects (12/384 screened reads). Its owner already had negative times. The HC logged all ten wall events in this group about 1.249 s after its first check. No other wall events. One soldier event per receiver per group. All 16 later exposed reads gave 4 with positive personal times and list membership. Thus even the sign of the timestamp can differ between nearly contemporaneous observations of the same actors. The inspections are sequential RPC calls, with no claim of simultaneous sampling.

The two timing variations also passed 400 member reads each. Across the five missions, 120 of 1,920 screened member reads had the empty form. All 80 exposed reads passed. The journals identified 20 soldier events and 74 wall events, counting one event on each receiving process separately. These observations disprove an owner-only explanation. Neither time since creation nor a range boundary has been isolated as the sole cause. The two sign values were observed for unknown, screened actors in the same roles. New subscriptions can see multiple structural objects in one frame. Check object type, side, local authority and later evidence independently. No new timer or decision rule follows from these measurements.

**Verdict for knowledge.** High confidence in these counterexamples under the tested build and scenes. An isolated owner-side trial could record group and subject as a reason to recheck eligible local members later. Keep the cause and time of any scripted intervention. Preserve subsequent state checks for loss, changed sight history, side and ignored-target status. The event alone cannot implement a per-soldier contact feed or safely replace the danger FSM. No test here establishes a universal defer interval, enemy classification rule, mechanism for replicated knowledge or behaviour on a human client. No event-triggered decision was implemented.

## Group loss

**Question.** Can a group observer count a loss once on the right peer, including loss of the leader? Can the same signal stand in for the [danger queue's](../../addons/main/lib/fsm.sqf) per-soldier casualty cue? Group membership, a dead actor, a new leader and what each survivor has perceived are separate observables. The [historical proposal](../checkpoint_roadmap_2026_12.md) considered using the group event for nearby members.

[Scene](probes/events/loss.sqf) and [registration](probes/events/losses.sqf). One fresh group of three with no opponents in the ordinary comparison. Check the live roster, unit identities, actual leader and stable group and actor ownership on both peers. Have the owner apply one administrative `setDamage 1` in an unscheduled block to the designated member. Cross leader and subordinate loss with each owner. Reverse order and swap sites on the next mission. Ordinary cases observe at least four seconds after the request and one extra quiet second. Use real changes in the original actors' life states as confirmation independently of event delivery. There is no simulated engagement and no inference about attribution.

Attach the group's `UnitKilled`, the affected object's `Killed` and a mission `EntityKilled` observer on **each** peer. Match actual recipient and subject and capture the argument types, life state, group and object locality, membership, counts and leader in each callback. Also observe the issuer's immediate return, the first strictly later frame after each event, every changed frame and each closing check. Compare frames only on the same process. The sampler checks frame coverage against the interval to detachment. It does not require a particular relationship between death, the callbacks, removal from the group or replacement of its leader.

**Rejected pilot.** The first new observer used an early exit inside an array filter when a pending event was still in the current frame. With several pending events the next filter received a boolean and raised repeated script errors. Exclude the entire mission despite its completion marker. The corrected version returns a boolean for each pending item and verifies a separate sample exactly one frame later for every event. Applied the same precaution to the knowledge probe. No such errors in accepted contact missions.

**Native four-second comparison.** Two fresh missions with all four owner and role combinations. The first owner check after about 4 s still counted all three members in each group. At the last check, 5.080–5.164 s from the owner's mission callback, six of eight groups still included the dead member. Three of four groups losing the leader still named that same dead leader. Two HC-owned groups in the first mission had removed the subject by then, first observed at +4.782 and +4.579 s. In the second, reversed mission neither HC-owned group had done so. Keep both outcomes.

**Longer observations.** Two fresh ordinary missions with a 12 s window, one native and one normal. Same arrangement as the first native mission. All four dedicated-owned groups still counted the subject at +13.08–13.12 s, including both former leaders still in the leadership slot. All four HC-owned groups had removed the member by then. Owner reads first showed removal at +0.665 and +5.202 s in native, +4.562 and +4.882 s in normal, in subordinate then leader order. Site, initial transfer, actor orientation and ownership are confounded here. The controlled view comparison below also gives examples of early removal on the dedicated owner. There is no reliable cleanup deadline from these calls.

### Sequence on each peer

In the four ordinary missions, 16 losses gave 16 matching group callbacks on the owner, none on the other peer. The same held for the object callback. Both processes saw one mission event per loss. No extra or unmarked events. The following sequence held in every group. Frame zero is the local `EntityKilled` frame on each receiver independently.

| Receiver and stage | Frame | Subject alive | Life state | Original group roster / live |
| --- | ---: | --- | --- | --- |
| Owner `UnitKilled`, then `EntityKilled`, inside the command | 0 | No | INJURED | 3 / 2 |
| Owner on returning from the command | 0 | No | DEAD | 3 / 2 |
| Owner `Killed`, then first changed sampler read | 1 | No | DEAD | 3 / 2 |
| Replica `EntityKilled` | 0 | Yes | HEALTHY | 3 / 3 |
| Replica first changed sampler read, later in that frame | 0 | No | DEAD | 3 / 2 |

The arguments to `UnitKilled` had types GROUP, OBJECT, OBJECT, OBJECT, BOOL, OBJECT, BOOL. Both other callbacks had the same suffix starting at the subject. For this simple command the second object was the subject itself and the third null in all 64 callbacks. The group callback correctly identified the original group and subject. Neither that identity nor the live count means leadership has settled. For example, in the first corrected native mission the HC-owned leader was still leader at `UnitKilled`, at the first later frame and at +4.053 s. On the HC the roster and new leader first changed together at +4.579 s. On the server replica the replacement appeared at +4.556 s from its own mission event, followed by roster removal at +4.577 s. These are local sequences.

### Does the group signal stand in for a personal danger cue?

The full-detail [layout](probes/events/arrange.sqf) puts the subject 24 m forward of the midpoint between two stationary survivors 18 m apart, both directed toward it. One has a clear ray. A concrete screen blocks the other. Check the screen with a fixed reference 1.55 m above the intended spot. Also read rays to a point 0.8 m above the actual position and to the subject’s current eye. Check before the transition, with the screen still up, after removing it and in the quiet second. The [temporary owner observer](probes/events/watch.sqf) records causes reaching the release queue handler before its filters and the results of calls to raise alertness. Both bindings are restored at detachment. The checks include owner eligibility and full detail. A ray is a geometry check. It does not prove recognition. A queue observation measures what the addon received at this entry point.

**Geometry pilot excluded.** The initial test used the 0.8 m endpoint alone for the clear-ray criterion of at least 0.9. After the transition, two groups had readings around 0.886 and failed. The subsequent missions retain that measurement and use a fixed reference independent of the falling model, requiring at least 0.9 for clear and at most 0.01 for blocked. After the closing check, add an inactive opposing actor 29 m forward of the midpoint for 11 s. This positive control tests the same observers on a different real cause, without putting the contact in the loss window.

**Visibility and group state.** `lossView` and `lossHidden` differ by one screen. In both, open the second member's screen after 12 s. In `lossView` the first survivor has a clear view throughout. In `lossHidden` the first survivor never has it. Reverse order, sites and layout and change both waits to 18 s for the reversed cases. Check the roster on the owner continuously. Positive times below are seconds from that owner's group callback, except the delays from screen removal measured on that same process. Closing checks are about 25 or 37 s from the callback.

| Fresh mission | Removed before opening | First removed after opening | Still listed at close |
| --- | --- | --- | --- |
| lossView | 4/4 at +2.551–8.501 | 0 | 0 |
| lossHidden | 0/4 | 1 at +11.424 from opening | 3 |
| lossViewReverse | 4/4 at +1.447–9.041 | 0 | 0 |
| lossHiddenReverse | 0/4 | 4 at +1.717–10.140 from opening | 0 |

The group event itself arrived at the administrative loss even with both views blocked. Removal before opening occurred in 8/8 groups with one clear view and 0/8 with both views blocked, across four missions. The delay to membership change depended strongly on this arrangement. This does not identify the underlying process. The ray and the exposed member's orientation, proximity and group communication are all possible influences. The first opening in a previously screened group gave no immediate roster change. In these four uncredited missions no survivor got a cause 5 through the quiet close. Each survivor got at least one cause 0 in the separate positive control.

**Separate positive control.** Both hidden missions then gave an unexpected opportunity to check the [release personal sight filter](../../addons/main/lib/fsm.sqf). Each of 16 surviving soldiers received two cause 0 entries. The eight still behind their screens ended with `knowsAbout` 4 and negative sight times, the eight with an open view with 4 and positive sight times. Only the latter got a successful contact alert raise, once each. No one was alerted before the contact control. This comparison has no bearing on list timing at earlier `KnowsAboutChanged` callbacks.

In the reversed mission additional instrumentation at queue entry confirmed the identity of the new contact in all 16 entries. The four exposed members had a clear eye ray, personal sight time, both knowledge flags and 4 in all eight entries. The four remaining screened members had a blocked ray, negative sight time, group flag and 4 in all eight. In four of these eight entries even their unit flag was positive. A raw cause 0, unit flag or scalar alone would overstate personal acquisition in these examples. A separate personal sight check already distinguishes them, subject to the [limits of the sight timestamp](engine_knowledge.md#what-the-fields-could-distinguish).

### Does the source in the event mean the survivors know it?

The ordinary loss has no independent attribution. Use the optional killer and instigator slots of [setDamage](https://community.bistudio.com/wiki/setDamage). The person issuing a mission command can supply an identity. Does that alone establish knowledge on either peer? Use the same full-detail setup. Put a single inactive server-owned east actor behind a separate concrete screen 80 m south of the observers' midpoint. Keep both eye and aim rays blocked throughout. In `lossControl` supply two nulls. In `lossCredit` supply this actor in both slots. Verify actual identifiers in the callbacks independently on both machines. Verify what each survivor could read about this actor inside the callbacks and at the four inspections. In later runs also check at queue entry. This is a scripted attribution test. It cannot establish what would happen in an ordinary encounter.

**Exclusions.** The first 750 m pilot had zeros in initial sight fields and failed the negative-time control. This prompted the [separate check of unknown states](#two-kinds-of-unknown). Keep it out of the attribution comparison. A bracket error in the additional list logger invalidated the next attempt before a usable stimulus. A later reverse comparison printed a client object-not-found message for the second subject immediately after journal collection. Reject the entire mission. Stagger cleanup after both observations finish and remove the original subject last for subsequent runs. No cause for the network message was confirmed.

**Full-detail comparisons.** Four groups per row. Each loss still gave a group callback on the owner and a mission callback on both peers. Compare the observation of a cause 5 reaching the release handler with what each local recipient could read. The initial arrangement put dedicated groups at the first site and HC groups at the second. Reverse changes sites, order and survivor positions. `lossCreditAged` adds nine seconds before the dedicated groups' final setup. At the pre-loss mark on the server, those groups were 14.316–14.328 s old compared with 13.632–13.655 s for the HC groups. In the preceding reverse mission the respective ages were about 5.3 and 13.7 s.

| Mission | Nominee matched in UnitKilled | Cause 5 on exposed survivor, dedicated groups | Same on HC groups | Cause 5 on screened survivor |
| --- | ---: | ---: | ---: | ---: |
| lossControl | 0/4 | 0/2 | 0/2 | 0/4 |
| lossCredit | 4/4 | 0/2 | 2/2 | 0/4 |
| lossCreditReverse | 4/4 | 1/2 | 0/2 | 0/4 |
| lossCreditAged | 4/4 | 1/2 | 2/2 | 0/4 |

- Both attribution slots matched the hidden actor in all 48 callbacks across the 12 credited groups. The survivor reads in those callbacks still had 0, both flags false and negative sight time, including inside `Killed`. An identified source in the callback does not establish that either surviving soldier has perceived it.
- The six positive queue entries gave six successful casualty alert raises. Each went only to the initially exposed member. The second member received no such cue even when subsequently exposed to the body. At queue entry the first eye ray to the subject was clear and the other blocked. Four HC entries occurred after the command returned in the same frame, before `Killed`. The two dedicated entries were 3 and 12 frames later than the group event. The four entries with extra source checks in the reverse and longer setup runs all named the nominee. Knowledge was still negative or zero at those calls.
- In precisely those six groups the owner later reported 1.5, both flags true, reported side EAST, error 200, list membership and a negative sight time on **both** survivors at all three later checks. All measured eye and aim rays to the nominee stayed blocked. Reads stayed at the unknown baseline on the other six owners, on all twelve non-owner copies and on both copies of the four null controls. This association does not identify the mechanism. No membership, ownership, site or timing rule alone explains the cue.

**Matching the knowledge signal.** For a new set of comparisons, also attach a group knowledge observer restricted to the nominee on both machines. In native `lossCreditAged`, two of four owners, both on the HC, received a knowledge callback between `EntityKilled` and the return of the administrative command. Its new and old values were 1.5 and approximately 0.000022. Both surviving members read 0, false flags and a negative sight time in that callback. The first later inspection already showed the same 1.5 report on both survivors in those groups. The two dedicated owners and all four non-owner copies stayed unaware. The native comparison has no observation of the release queue. It establishes that neither CBA nor bCombat is necessary for the report.

In a second native mission (`lossCreditReverse`) exchange sites, placement and order and use the shorter setup for dedicated groups. Add a changed-state sampler with at least 0.04 s between reads. The same two owner roles on the HC received the event within the command. Both members' sampled scalars in those groups first became 1.5 at +0.463 and +0.465 s from those events, 23 local frames in each case. Both flags turned true without personal sight. Even the object callback one frame after the loss was early. This gives direct counterexamples to assuming the scalar must be readable one frame after a knowledge callback. All other sampled copies stayed at zero.

In full-detail `lossCreditHidden`, keep both survivors screened at the loss. Four matching group events with explicit source. No cause 5, nominee notification, positive scalar or knowledge flags in any group, including after opening one screen at 12 s. Two groups removed the member 8.265 and 12.542 s after opening. The other two still listed it at the quiet close after 25 s. The later independent contact again gave cause 0 twice per survivor with successful contact raises confined to the four with an open view.

**Repeat with the changed-state sampler.** In full-detail `lossCreditAged`, the repeat with both additional observers yielded 0/4 cause 5 deliveries, 0/4 nominee reports on the owner and no positive scalar on either copy. All four sources matched and all four rosters changed by +3.110 s. All eight surviving soldiers later got two cause 0 entries apiece and a successful contact alert. The first and second missions using this layout gave 3/4 and 0/4 respectively. The second adds measurement calls. Do not infer a rate or attribute this difference to a particular call.

**Order in one full-detail group.** Run `lossCreditReverse` with the same two observers as the native reversed comparison. One HC-owned group losing its subordinate gave this local sequence. Three other groups had neither a nominee report nor a casualty cue. No replica got either.

| HC observation in group 3 | Local frame from UnitKilled | Both survivors' scalar for the source |
| --- | ---: | --- |
| UnitKilled, EntityKilled, then KnowsAboutChanged with new value 1.5 | 0 | 0 |
| Command returned, then cause 5 naming the source and successful casualty raise on the exposed survivor | 0 | 0 at queue entry |
| Killed | 1 | 0 |
| First changed positive sample at +0.465 s | 23 | 1.5 |

Only one such joint sequence was observed with all sensors installed. Across the five one-screen credited full-detail missions the cause 5 total was 7/20 on the exposed survivor and 0/20 on the other. All 20 group events named the source. The two native missions establish the possibility of the report independently of the release queue. They cannot establish which internal engine path produced it. The positive times depend on the sampling cadence.

### A downed leader

The [historical discussion](../checkpoint_roadmap_2026_12.md) also distinguishes a downed member from a later death. Use the game state transition already exercised by [the task invariants test](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf). The owner first uses `setUnconscious true` in the ordinary scene. Confirm `alive`, `INCAPACITATED` and all three live members on both peers after at least six seconds. Only then apply the ordinary administrative loss. There are no medical or revive mods in this comparison.

In native `lossDown` and normal `lossDownReverse` all eight original subjects were alive and incapacitated on both peers through the pause. No group, mission or object loss event during it. On the four owners whose **initial leader** was incapacitated, the first changed sample showing a living replacement came 0.008–0.020 s after the request. At inspection all four groups still counted three live members and both processes named the replacement. Do not count these as four more leader deaths at the second request.

At the actual administrative loss 6.080–6.171 s after the first request on the owner, the [ordinary callback sequence](#sequence-on-each-peer) repeated eight times. The owner group and mission callbacks read dead by `alive` with life state still INCAPACITATED. The replica mission callback read alive and INCAPACITATED. On the owner the command returned with DEAD and `Killed` came one frame later. These data give no basis for handling a downed actor as a death or assuming a dead leader will be replaced faster than a living one.

### Delivery and decision for group loss

Count each group once per receiver. All are new groups of three on a stable owner with handlers already attached. Count the one death per group in the downed comparison, despite two separate state transitions. Each mission contributes two groups per owner. These are matched administrative transitions, with deliberate changes of view, order, initial role and attribution.

| Arm | Fresh missions | D owner, D / H UnitKilled | HC owner, D / H UnitKilled | Killed at owner / other | EntityKilled on each peer |
| --- | ---: | --- | --- | --- | --- |
| Native | 6 | 12 / 0 | 0 / 12 | 24 / 0 | 24 |
| Normal | 2 | 4 / 0 | 0 / 4 | 8 / 0 | 8 |
| Full detail | 11 | 22 / 0 | 0 / 22 | 44 / 0 | 44 |

All 76 confirmed losses had one owner group callback within the command, one owner object callback one frame later, and a mission callback on both peers. The first changed frame sample on the replica showed the death in its mission callback frame, despite that callback still reading alive. No unmarked loss events. In the full-detail comparisons every surviving observer reached the release queue on the separate positive contact, including those without an earlier casualty cue.

**Recommendation.** High confidence in the delivery pattern for these scripted transitions on this build. A local instrumentation trial could use the group event as a single prompt to check bookkeeping. There is no evidence here to justify broadcasting a casualty response or inserting an event identity or position into all members' knowledge. Preserve the per-soldier checks and distinguish a potential change to the roster from an actual new leader. Moderate confidence in the visibility association with roster removal. Low confidence in predicting the casualty cue for any individual loss. No inference for an unsupported attribution, another damage path, group deletion on last member loss, registrations made during transfer, JIP, a human leader or a revive framework.

## Nearby simulation effects

**Question.** Does a local actor get `AmmoExplodedNear` when a different machine generated the effect? Candidate failure modes include delivery only at the origin, different handling of protected listeners, filtering by site, duplicates on both replicas and a stimulus which never actually occurred. Test these independently of the [release hearing relay](../../addons/main/lib/event_handlers.sqf) and of any decision to act on a cue.

[Scene](probes/events/effects.sqf) and [registration](probes/events/effect.sqf). The [earlier proposal](../checkpoint_roadmap_2026_12.md) considered this event for individual AI. Reuse the synthetic VR object in [the MP hearing fixture](../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf) without invoking the mod's handler or sending a manual relay. The creating machine must confirm one `Explode` on the matching live, local token. Compare that with `AmmoExplodedNear` and `Explosion` handlers on **both replicas** of each of three stationary actors. Two equidistant west actors on opposite sides of the midpoint have different owners. A distant control belongs to the creator. Use fresh actors and swap origin, site, sides and order. Do not search for a radius. The default protection in this probe matches the hearing fixture. Use `effectDefault` for unmodified damage permissions.

Check actor identities, locality, positions and initial state after settling both owners. Check each signature and the affected actor inside the callback. Compare token identity only on its creator. Record the result of the request separately from the event count. Check both peers again after the window and after an extra quiet second. Require the stimulus control and full journals even to count silence. A virtual effect, an event at one process, an actor's state and an addon response are four separate observations.

To separate event delivery from replication, attach a mission `ProjectileCreated` observer on each peer before issuing the request. Keep matching objects in a local array. A journal ordinal on one process has no meaning on the other. In the delayed comparison, pause 0.7 s and request a presence check on both machines before activation. This is a check for receipt and survival of the object up to that sample. The effect itself must still be confirmed on the creator. Also check the site with the XY position received by `Explode`. The loaded comparisons add a passive bus subscription. Only full detail uses the [temporary queue observer](probes/events/watch.sqf). The loss probes began at `bbdd7c9`, the stricter log reader at `984b9f6` and the effect probes at `7314b66`. Later variants add sensors and checks, with the final files retained alongside this report.

**Rejected calibration.** Array indexing the mission event argument in the first pilot raised four type errors despite a fixture pass marker. Discard the mission. Use `params` as in the stock test and record the raw argument type, independent of the other event signatures.

**Corrected pilot.** One native mission at the south-west site with two effects, one per origin. Six actors in all. Both peers observed one creation per effect with raw argument type OBJECT. The creation callback on the origin ran in the frame *after* the object creation and activation commands returned. Both origins confirmed one matching live local `Explode`. For each, the creator then received `Explosion` on both nearby actors followed by `AmmoExplodedNear` on both actors in that same frame. The other process saw neither entity notification even for its own local actor. No notifications on either copy of either distant control. These observations motivate the replication and timing controls below.

In this scene the entity index and object ordinal can be checked locally. All four nearby callbacks gave object, object, array, array, string and four scalars. The first object was the actor. The second was live, local, equal to the creator's token and found at ordinal zero in the local creation observer. Its class matched the fifth argument. The `Explosion` signature was object, scalar, object. The `Explode` signature was object, array, array. Do not infer a second effect from these three registrations.

### Crossing the origin with the owner

Two fresh native missions, `effect` and `effectReverse`, four effects each. The sites were around [1120,1260] and [7100,5400] in VR. Each new trio of actors has a different midpoint, stepping 40 m in Y with sequence index. The two near actors were 4 m from that midpoint, the comparison actor 180 m. Swap the two near positions and reverse the order of the four origin and site combinations. Distances were checked against the creation point and actual event position. These are fixture coordinates, with no threshold inference.

| Origin | Near actor owner | D receiver | HC receiver |
| --- | --- | ---: | ---: |
| D | D | 4/4 | 0/4 |
| D | HC | 4/4 | 0/4 |
| HC | D | 0/4 | 4/4 |
| HC | HC | 0/4 | 4/4 |

Each cell is deliveries of `AmmoExplodedNear` per confirmed local simulation effect for that actor role. The same table holds for `Explosion`. The two rows per origin share the stimuli. No additional events on any of the 16 distant copies. Both processes saw one created object in every case. One matching `Explode` occurred at the intended XY on each creator. Its two nearby entity notifications of each kind followed it in the same frame. The command itself had already returned, 2–7 local frames earlier on D, one on H. No event outside the marked intervals. Final checks on the creator were at +5.074–5.174 s from its matching `Explode`. A nearby actor's owner could miss both entity events even with a copy of the simulated object.

### Controls for object lifetime

**Replication before the request.** Native `effectWait`, original layout. The delay to the request measured on each origin was 0.740–0.808 s. Both processes had already registered the object in all four trials, local on the creator and non-local on the other machine. All eight presence checks confirmed it still existed before the request. The creator again received both entity events for both near actors after each confirmed effect, 8/8. The other machine had 0/8 even with its copy of the object. Waiting for replication to start did not recover the missing callbacks.

**Keep it alive longer.** In native `effectWaitLong` the same checks found both copies still present just before explicit activation at +4.040–4.096 s from creation on the origin. Both entity events for 8/8 nearby actors there. Neither event for any of the eight on the other peer. No copy still present at either closing check. This extends the replication control without fixing a universal lifetime threshold.

**Two additional exclusions.** A check for ignored network updates found a different type from the Type_120 seen during stock transfers. The first automatic and first relocated runs each logged a Type_143 update ignored for the same HC-owned actor, `2:131`, while assigning it for the third effect. This was before placement, attachment and the passing locality checks. The actor subsequently missed its nearby notification in both. The HC was also silent for the other nearby actor. The messages cannot be attributed to a particular internal cause. Set both missions aside as potentially confounded. The reversed comparison and fresh repeats of both original arrangements with the final observer set were free of this diagnostic. Use these three clean missions below. The excluded missions gave both callbacks on H for one of the four D-origin effects.

**Remove explicit activation.** Keep the delayed scene. After both presence checks mark the observation period but omit `triggerAmmo`. Let the game run the object to completion. Observe for eight seconds from the marker and one more quiet second. Require the same positive origin control. Compare in original and reversed order and with only the HC slot relocated to [7050,5200] at startup. Confirm the slot on both processes. All 12 effects had both copies present at the early inspection. Closing inspections were +4.822–4.999 s from the creator's own `Explode`.

| Native mission | D received HC-origin actor callbacks | HC received D-origin actor callbacks | HC outcomes by distance from its slot |
| --- | ---: | ---: | --- |
| effectNatural | 4/4 | 2/4 | Neither at 286 m, both at 7568 m |
| effectNaturalReverse | 4/4 | 4/4 | Both at 7545 and 398 m |
| effectNaturalRelocated | 4/4 | 2/4 | Both at 7120 m, neither at 284 m |

The creator still saw 24/24 near `AmmoExplodedNear` and 24/24 near `Explosion` notifications. Each remote receiver saw `AmmoExplodedNear` for both actors or for neither. All 20 remote deliveries included a live **non-local** object matching the receiver's single creation ordinal and class. The other process had **no** matching `Explosion` in 24 actor observations. All 24 distant copies were silent. Thus the two entity events are observably different. Neither being near the HC slot nor seeing the object on both peers guarantees remote delivery. The sharply divided pattern for [FiredMan](#crossing-the-hc-location-with-the-listener-location) does not predict these outcomes.

### What can the object observer establish?

A [release comment](../../addons/main/lib/event_handlers.sqf) assumes `Explode` fires only on the owner. Local objects take that path. The server can use `Deleted` for a remote player without the addon. Check both handlers directly on each copy. Keep the independent creator's `Explode` control. In `effectTrack` and `effectTrackNatural` install the two extra observers after the pause on the one object matched by the creation observer. Check locality, registration, identity and XY error at callbacks. The extra `Explode` observer on the origin is deliberately a second registration, with a different journal label (`echo`). One game event can produce two observations there.

**Observed with manual activation.** In native `effectTrack` all four origins saw both the extra `Explode` and `Deleted`. All four non-local copies were present at registration and neither hook ran there. The first tracked missions logged the presence check and any callbacks. Later runs also counted remaining objects on each peer at the two closing inspections.

**Observed with the game in control.** For `effectTrackNaturalReverse` change sites, actor positions and order as before. In `effectTrackEarlyNatural` keep the original arrangement and install the extra hooks immediately in the creation handler on each peer. Each of the eight registrations in that last comparison was in the local creation callback frame. In the table each denominator counts effects from the **other** machine. The last column counts effects giving notifications for both near actors on the remote process.

| Native case | D remote Explode | H remote Explode | D remote Deleted | H remote Deleted | Remote AmmoExplodedNear pair |
| --- | ---: | ---: | ---: | ---: | ---: |
| effectTrackNatural | 2/2 | 1/2 | 2/2 | 0/2 | 3/4 |
| effectTrackNaturalReverse | 2/2 | 0/2 | 2/2 | 0/2 | 2/4 |
| effectTrackEarlyNatural | 2/2 | 2/2 | 2/2 | 0/2 | 4/4 |

The creator's extra observers saw both events in 12/12 trials. All nine remote `Explode` callbacks identified the registered copy with `local` false. On that receiving process both nearby actors then received `AmmoExplodedNear` in the same frame. Where the remote object callback was absent both nearby actor handlers were silent. In the two missions with closing counts the non-local copy was gone at both checks in 8/8 cases, including all four HC cases without `Deleted`. In two of those four cases the HC had already seen `Explode`. The release's **owner-only premise is too strong**. Do not generalise the HC result to its dedicated-only fallback for a human shooter. With no parent assigned, the early comparison read two nulls from `getShotParents` on both copies at creation and at inspection, and in all 16 nearby actor callbacks.

**Assign a game source.** In native `effectTrackEarlyParent` and `effectTrackEarlyParentReverse`, use the same arrangement with the early hooks. Set both source slots to the distant control already on the creator. Check `getShotParents` at the command, inside the creation callback and on each peer before the observation, then inside the object and entity notifications. There is no actual shooter action. The test concerns the identity supplied in the fixture.

All 16 copies gave the expected control actor in both slots in the creation and early inspection. All 16 near `AmmoExplodedNear` callbacks on the creator and all ten on a replica also resolved both slots. In the two receiving directions the dedicated machine saw four of four non-local `Explode` and four `Deleted` events. The HC saw one of four non-local `Explode` and zero `Deleted`. The non-local object was absent by both closing checks in every case. Three of the four server-origin effects thus gave neither hook nor nearby actor callbacks on H, despite the source being available to read. An identity in this metadata does not establish personal AI knowledge or a permission to use it.

**Early registration with explicit activation.** In native `effectTrackEarly`, again wait for both presence checks, but issue the activation command. All four remote copies were present when both hooks were installed at creation. None gave either hook or nearby entity event remotely. None remained by the closing checks. Both object hooks ran on each creator. The earlier absence of callbacks in `effectTrack` therefore does not require late registration.

### Role of actor protection and timing

Change only damage permissions relative to the original immediate and automatic scenes. The protected case set `allowDamage false` on owners. Its replicas still reported true for that setting. In the two new native missions `effectDefault` and `effectNaturalDefault` all three actors began alive and undamaged, with the default permission on both peers. The creator received both entity callbacks for all 16 near actors across the eight effects. With explicit activation the other process saw none. With ordinary timing it saw six of eight `AmmoExplodedNear`, no `Explosion`. Protection is unnecessary for the missing event.

All 16 near actors were dead on both machines at the post-window checks, the eight control actors still alive. In the creator's two kinds of entity callback, all eight local near actors already read dead with damage, the eight non-local ones still alive without damage. Among six `AmmoExplodedNear` callbacks on the other machine, two read dead and four alive. Each state occurred on both a local and a non-local actor there. Neither event delivery nor the observed state at the event serves as a count of affected AI on the other peer. Reading `alive` is still essential when deciding whether there is any action to consider.

### What does the addon receive?

**Gates.** Normal `effectTrackEarlyParent` found all twelve owned actors eligible but outside detail. Hearing was enabled. Both processes saw both near actor callbacks of type `AmmoExplodedNear` for all four effects. As in native, both remote copies on D produced `Explode` and `Deleted`. H saw both remote `Explode` but neither `Deleted`. The assigned control appeared in both parent slots on both processes. No bus event in eight receiving windows. This is expected because these objects were created directly. The [normal registration path](../../addons/main/lib/event_handlers.sqf) starts with a firing event. No assumption of a working bus follows from this comparison.

**Full detail.** Repeat with full detail, the [queue observer](probes/events/watch.sqf) and a temporary observer around the unscheduled entry to [the FSM trigger](../../addons/main/lib/fsm.sqf). Preserve and call the original functions and restore them at detach. Distinguish a cause reaching the danger queue from the label passed to the trigger. In this release, a positive queue penalty passes event 9. The [Hit handler](../../addons/main/lib/event_handlers.sqf) uses event 11 and can filter an identified friendly source. A call ending in true indicates that suppression accumulation accepted the call. It says nothing about the eventual decision.

In `effectTrackEarlyParent` all twelve owned actors passed eligibility and detail. The creator saw 8/8 nearby callbacks. The remote peers saw 6/8, including one of two server-origin pairs on the HC. The assigned actor was friendly. No queue cause, trigger call, alert raise or relay. Repeating without attribution in `effectNatural` produced 4/8 on the remote peers. Immediate explicit activation in `effect` gave 0/8 there. Both of these latter missions still gave 8/8 on the origin and no danger queue or relay activity. **Each nevertheless produced four successful event 11 calls with a positive penalty**, on precisely the four near actors owned by the other process. This includes all four actors without a local nearby notification in the explicitly activated mission. The probes recorded no damage on any of those actors at either closing check.

**Check the other signal.** Add per-actor `Hit` and `Suppressed` observers on both processes. At each inspection also record the last hit stamp and whether the release suppression level is positive. In full-detail `effectContact` keep the uncredited ordinary lifecycle. After both closing checks face the two near actors towards a new, inactive opposing soldier. Confirm identities, clear geometry, personal timestamps and arrival at the same queue observer. This last stage is a positive control outside the effect window.

All four actors on the non-origin owner received one `Hit` each on that owner. Neither source field identified anyone. Its damage argument passed the release threshold, while the recipient itself read alive, damage disabled and no damage. In three cases the local `AmmoExplodedNear` ran 1, 6 or 8 frames earlier. In one it was absent. All four hits were immediately followed in the same frame by an accepted event 11 call. Four new hit stamps and positive suppression levels persisted through both later checks. No `Hit` on the other four near owners, no `Suppressed` events and no danger cause through the quiet close. Do not equate the engine's `getSuppression` read with the addon's suppression level.

In the subsequent positive control, all eight near actors saw the new contact and received two cause 0 entries apiece with the correct subject. Exactly the four without the preceding event 11 got a successful contact alert raise. This fits the [existing check for active suppression](../../addons/main/lib/fsm.sqf). There was no synthetic call to the queue. These are observations about the entry path and gates in this scene.

**Protect both copies.** In full-detail `effectAllNatural` and `effectContactAll`, set `allowDamage false` on both peers and require `isDamageAllowed` false on both copies before the effect. This is the only intervention relative to `effectNatural` and `effectContact` respectively. The former comparison also gains the extra observers. These two new missions had zero hits and zero positive penalty triggers for the 16 nearby actors despite 16/16 nearby notifications on the creators and 12/16 on the other processes. In `effectContactAll` every near actor later received cause 0 twice and a successful contact alert. All views and subject identities passed as before. The previous owner-only comparison had four successful raises in eight.

**Remove remote nearby notifications as a competing explanation.** Repeat the immediate `effect` case with Hit observation. Four confirmed effects per mission, each with one near actor on each owner and a distant control. In native and full detail the four actors owned by the non-origin peer each received a Hit there, despite zero remote nearby callbacks. None on the other four actors. Both peer directions are represented. This occurs without CBA or bCombat. In full detail all four Hits were followed by an accepted event 11 call. With the same observers in `effectAll`, the one change of protecting both copies again gave zero Hits and zero event 11 calls. Local nearby delivery at the creator remained 8/8.

**Normal, no trigger wrapper.** With the same immediate stimulus all twelve actors passed the AI predicate and were outside the release detail range. The four actors on the non-origin owner still got the hit, a new `bcombat_last_hit` and a positive `bcombat_suppression_level` at the next two checks. The owner-only damage permission on all four was false in the hit, with no measured damage. No bus receipt. This does not require an instrumented release handler.

**Friendly source with both observers.** Repeat full-detail `effectTrackEarlyParent` with the additional sensors. Again 6/8 nearby actor notifications on the remote peers, with the HC missing the opposite site this time. Four Hit events for the actors on the non-origin peer. All named the friendly control in both slots. None gave event 11 or a hit stamp. This agrees with the friendly attribution filter. There was no observed `Suppressed` event in any of the missions with this extra sensor.

**Fixture implication.** For an experiment that requires no hits, verify the permission and event stream at both the origin and the owner. The owner can be protected and still receive a hit with no corresponding damage read. In this scene setting the permission on both processes eliminated the extra event and its later suppression. This is a fixture control, with no proposed change to mission permissions.

### Counts across effect comparisons

29 accepted fresh missions, 114 confirmed effects. One pilot had two effects and the other 28 missions had four. Exclude the script-error pilot and both Type_143 setup cases. Each effect has two nearby actors, one local to each peer, giving 228 near actors and 456 receiver rows. All 228 copies at origin gave one `AmmoExplodedNear` and one `Explosion`, with the former in the same frame as the creator's matching `Explode`. No `Explosion` on the other receiver. No nearby or Explosion notification on either copy of the 114 distant actors. All positions, identities and ownership checks passed. No callbacks for either entity event outside the marked window.

Across the 64 automatic effects the owner of the other nearby actor also got the event in 48 cases. For the 50 explicitly activated effects it received none.

The decision-relevant denominator below is **one actor per effect**, the near actor owned by the process **other than the creator**. Count its `AmmoExplodedNear` receipts on that actor's owner. The same process had the same result for the second, non-local near actor in every trial.

| Arm | Explicit, D received from H | Explicit, H received from D | Automatic, D received from H | Automatic, H received from D |
| --- | ---: | ---: | ---: | ---: |
| Native, 18 missions | 0/17 | 0/17 | 18/18 | 9/18 |
| Normal, 2 missions | 0/2 | 0/2 | 2/2 | 2/2 |
| Full detail, 9 missions | 0/6 | 0/6 | 12/12 | 5/12 |
| All | 0/25 | 0/25 | 32/32 | 16/32 |

### Decision on a new listener

High confidence in these counterexamples on the measured build. Both nearby handlers can run for an actor the receiving machine does **not** own. A receiver-local `AmmoExplodedNear` observer can see a live non-local object. It can also miss the event. `Explosion` had no remote delivery in these scenes. The latter finding is especially important when validating a change using only the command-driven stimulus. A positive on the source owner would miss the missing remote cases.

**Keep the existing distribution path.** No evidence for replacing the hearing relay, its remote fallback or danger cause 4 with a local entity handler. A small diagnostic trial on mission-like effects could compare cause 4, `Hit`, the relay and the direct callback at each recipient before considering any extra response. Preserve actor locality, eligibility, hearing permissions, deduplication and source uncertainty. Do not convert the object metadata into knowledge of an unseen enemy.

The one synthetic class was created directly, with an optional friendly source. There was no normal firing action, no guarantee of a danger cause and no measurement of a notification radius. The same-frame matches and absence of independent responses in some cells leave open which internal path produced the callbacks. No evidence about a human shooter, JIP, dedicated-only addon deployment or effects generated by other mods. The receipt counts include multiple actors per effect, multiple effects per mission and deliberately varied conditions. They establish possibilities and counterexamples. They cannot estimate rates for live play.

## Reproduction

Use the [prerequisites](probes/README.md). Run from the repo root, one worker, fresh process per command. Choose a new log name for each run. The opt-in scenes use the normally seeded read-only volume and require the HC. They do not run the stock locality assertion internally.

```sh
D=$(mktemp -d)
P=docs/research/probes
python3 "$P/run.py" events --mode native --hc --case reverse --cycles 2 --window 1.5 --timeout 250 --log "$D/native.rpt"
python3 "$P/run.py" events --mode detail --hc --case relocated --cycles 2 --window 1.5 --timeout 250 --log "$D/shift.rpt"
python3 "$P/events/summarize.py" "$D/native.rpt" "$D/shift.rpt"
```

| Mode | Case | Cycles | Window (s) | Reader in `probes/events/` |
| --- | --- | ---: | ---: | --- |
| native | pilot | 1 | 2 | [summarize.py](probes/events/summarize.py) |
| native | grid, reverse, relocated | 2 | 1.5 | summarize.py |
| detail | grid, relocated | 2 | 1.5 | summarize.py |
| normal | grid | 1 | 1.5 | summarize.py |
| detail | cadence | 4 | 0.2 | summarize.py |
| native | commands, migrate | 1 | 1 | [orders.py](probes/events/orders.py) |
| normal | commands | 1 | 2.5 | orders.py |
| native | transfer, transferReverse, transferControl, transferNeutral, transferSwapped, transferCap | 1 | 2 | [transfer.py](probes/events/transfer.py) |
| native | transfer | 1 | 3.5 | transfer.py |
| normal | transferReverse | 1 | 2 | transfer.py |
| native, normal | contacts, contactsReverse | 1 | 10 | [contacts.py](probes/events/contacts.py) |
| native / normal | contactsHC / contactsHCReverse respectively | 1 | 10 | contacts.py |
| native / normal | contactsHold / contactsHoldReverse respectively | 1 | 15 | contacts.py |
| native / normal | contactsFollow / contactsFollowReverse respectively | 1 | 12 per stage, timeout 265 | contacts.py |
| native | contactsFollow | 1 | 15 per stage, timeout 280 | contacts.py |
| native / normal | contactsNeutral / contactsNeutralReverse respectively | 1 | 12, including 12 after forget only in reverse | contacts.py |
| native / normal | contactsNeutralForget / contactsNeutralWait respectively | 1 | 12 | contacts.py |
| native / normal | contactsReset / contactsResetReverse respectively | 1 | 10 (script only) | contacts.py |
| normal | contactsLate, contactsRepeat, contactsWait | 1 | 125 after a 60 s first hold, timeout 540 | contacts.py |
| normal | contactsDecay | 1 | 125, timeout 430 | contacts.py |
| native | contactsWait, contactsRepeat | 1 | 110 after a 60 s first hold, timeout 510 | contacts.py |
| native | contactsExpiry | 1 | 125, timeout 450 | contacts.py |
| native | contactsSplit, contactsSplitReverse, contactsSplitQuiet | 1 | 12 | contacts.py |
| normal | contactsSplit | 1 | 12 | contacts.py |
| native, normal | unseen | 1 | 12 | [unseen.py](probes/events/unseen.py) |
| normal | unseenReverse | 1 | 12 | unseen.py |
| native / normal | unseenAged / unseenEarly respectively | 1 | 12 | unseen.py |
| native | loss, lossReverse | 1 | 4 | [loss.py](probes/events/loss.py) |
| native, normal | loss | 1 | 12 | loss.py |
| native / normal | lossDown / lossDownReverse respectively | 1 | 6 per stage | loss.py |
| detail | lossView, lossHidden | 1 | 12 per stage, timeout 305 | loss.py |
| detail | lossControl, lossCredit, lossCreditReverse, lossCreditAged | 1 | 12 per stage, timeout 340 | loss.py |
| native | lossCreditAged, lossCreditReverse | 1 | 12 per stage, timeout 340 | loss.py |
| detail | lossCreditHidden, lossCreditAged repeat, lossCreditReverse repeat | 1 | 12 per stage, timeout 340 | loss.py |
| detail | lossHiddenReverse, lossViewReverse | 1 | 18 per stage, timeout 340 | loss.py |
| native | effectPilot, effect, effectReverse | 1 | 4 | [effect.py](probes/events/effect.py) |
| native | effectWait, effectWaitLong, effectTrack, effectTrackEarly | 1 | 4 | effect.py |
| native | effectNatural, effectNaturalReverse, effectNaturalRelocated | 1 | 8 | effect.py |
| native | effectTrackNatural, effectTrackNaturalReverse, effectTrackEarlyNatural | 1 | 8 | effect.py |
| native | effectTrackEarlyParent, effectTrackEarlyParentReverse | 1 | 8 | effect.py |
| native | effectDefault | 1 | 4 | effect.py |
| native | effectNaturalDefault | 1 | 8 | effect.py |
| normal, detail | effectTrackEarlyParent (repeat in detail with Hit sensors) | 1 | 8 | effect.py |
| detail | effectNatural, effectAllNatural | 1 | 8 | effect.py |
| detail | effectContact, effectContactAll | 1 | 8 plus contact, timeout 275 | effect.py |
| native, normal, detail | effect (repeat with Hit sensors for native and detail) | 1 | 4 | effect.py |
| detail | effect, effectAll | 1 | 4 | effect.py |

The notification reader emits one row per attempted stimulus. `valid` requires the expected decrement, no unexplained extra changes over the pair, and no callbacks outside the trial windows. Mismatched identities and missing journal rows raise errors. `local` is the peer owning the source, `remote` the peer owning the listener. `far` names the north-east **site** even after slot relocation. Use `source_to_slot` for actual slot distance. `alerted` is the presence of the listener's bCombat window. Once set, it cannot count later distinct alerts. For individual callback arguments, use `from journal import load` with the events directory on the Python path. Read the returned per-machine rows in sequence order.

The orders reader pairs each trial with two receivers. `before` and `immediate` are always read on the **issuer**, `final` on the indicated receiver. `during` counts callbacks within the command block. Only the issuer has comparable frame differences. The transfer reader prints both members for each peer and sampling stage. Group labels are shared between those rows. Count labels once. `selected` identifies the subject of the remote stop or its matched idle control. `same` compares the stored plan XY with the original order point, including when planning has stopped. The first two-second native comparison recorded the released endpoint. The retained probe adds the 0.25 s series used in the repeats. `samples` is populated on the new owner at release.

The [contacts reader](probes/events/contacts.py) emits one row per marked trial per receiver. `source` owns the group and `local` indicates whether this receiver is that owner. `subject_owner` is the intended owner of the subject. Member zero is the designated observer. The four bits after the scalar in each state are group, unit, nonnegative personal sight and filtered list membership. `before` and `after` use the bordering checks. `immediate` is the local call result. `next_actor` uses a later frame where instrumented. `wait`, `first_event` and `t_*` are local seconds from request where available, otherwise from mark. `from_first` places that origin relative to this peer's first request, if any. The `t_*` fields take the first **changed sample** satisfying each condition in that trial. A change to another field can qualify. Check the ordered journal before calling it a transition. Empty cells mean no matching record. Reject missions with unrelated identities, failed controls or unmarked events. A successful reader does not require positive acquisition.

The [initial-state reader](probes/events/unseen.py) prints one line per member per subject and inspection. Signed `offset` is distance north of the observers' midpoint. `zero` is the raw position zero-vector test. `again` is the sight timestamp on immediate reread. Count `events` and `wall_events` once per group and receiver, as encoded. The checks allow either timestamp for an otherwise unknown subject. Match each positive subject or wall event to a known network ID.

The [loss reader](probes/events/loss.py) prints a row per group and receiver. State fields give alive bit, life state, subject still in original group, subject in its roster, roster size, live count, original actor index of current leader and leader alive bit. `left`, `ungrouped` and `replacement` use the first changed state satisfying the field relative to that receiver's mission event. `observed` is the closing check on the same clock. `first_member` identifies the initially exposed survivor in one-screen comparisons. `left_from_open` is negative for a removal observed before the second view opened. `cue_frames` measures cause 5 entries from the same machine's mission event. Stage 1 starts before the loss, stage 2 removes one screen if present, −1 is the quiet close and 3 is the separate positive contact. Check the `body`, `danger`, `raise`, `contactQueue` and `verify` rows for each actor. Stage 3 is outside the membership and casualty comparison. Stage 7 for the downed state comes before stage 1. `during_down` lists any loss events in that pause. `reports` counts knowledge events for the nominee where that observer was installed. `report_frame` is relative to the local mission event. `source_delay` is the time between the first such knowledge event and the first sampled positive scalar for either member, where measured. It can be negative. Blanks include unmeasured fields.

The final effect fixture includes the extra Hit and Suppressed observers in all cases. The repeats refer to adding these during development. Use the same case name for a fresh repeat.

The [effect reader](probes/events/effect.py) emits one row per actor and receiver. Count the creator's `confirmed` stimulus **once per pair**. `local` refers to the actor, `origin` to the object. `n` counts nearby callbacks, `other` counts Explosion, `late` counts any of these outside the stimulus window. The state bits give local, alive, damage allowed, any damage, any engine suppression, then the behaviour string. `created`, `ready`, `remaining`, `echoes`, `deleted` and `bus` are per-receiver counts on index zero alone. `ready` counts objects still present after the delay and `remaining` gives the two closing counts. Parent indices are local actor indices, −2 for null, −1 for outside the trio. `automatic` marks the ordinary lifetime control. The request in that arm is only a marker. Check `origin_window` for the observation period after the actual event. Blanks include sensors that were absent in earlier versions.

In full detail, `causes` lists queue stage and cause. `raises` and `triggers` give stage, source or event, and success. The trigger also gives a positive-penalty bit before success. Stage 3 is the subsequent contact check in the two contact variants. `hit`, `passes`, `last_hit` and `penalty` use the additional registration from that comparison. The last two are the hit stamp and positive addon suppression flag at each of the three checks. Inspect the ordered journal for local chronology and registration details.

### Stock cross-check

Run the unmodified focused selection separately from the probes. A fresh log path is required for each invocation.

```sh
python3 docs/research/probes/run.py suite -k test_mp_hearing,test_ownership,test_hc_locality --hc --timeout 370 --log "$D/stock.rpt"
python3 docs/research/probes/records.py "$D/stock.rpt"
```

The first run passed all six tests with the HC connected and no harness script errors. Immediately after `SUITE_DONE`, the server printed one unexpected object-not-found diagnostic for `2:386`, Type_180. An unchanged fresh repeat gave the same six passes and diagnostic at the same point, this time for `2:389`. Both runs are excluded under the research criteria. The cause was not established. The stock verdict alone would miss both.

Split the unchanged stock cases over two fresh missions. The HC pair passed 2/2, including moving and holding cover and the hop transfer in `test_hc_locality`, then `test_mp_hearing`. The dedicated-only run passed all four ownership tests (`test_ownership`, `test_ownership_rules`, `test_ownership_fight`, `test_ownership_fight_leader`). No skips, script errors or unexpected diagnostics in either split run. This does not resolve the diagnostic after the combined HC run.

```sh
python3 docs/research/probes/run.py suite -k test_mp_hearing,test_hc_locality --hc --timeout 200 --log "$D/mp.rpt"
python3 docs/research/probes/run.py suite -k test_ownership --timeout 280 --log "$D/owner.rpt"
python3 docs/research/probes/records.py "$D/mp.rpt" "$D/owner.rpt"
```
