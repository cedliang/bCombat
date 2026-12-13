# Engine event delivery and locality

[Research queue](README.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Deferred engine integration](../decision_roadmap.md#5-deferred-opportunities) · [Probe](probes/events/probe.sqf)

## Answer

**Keep the hearing relay.** In isolated native tests the HC received both direct notifications near its slot and neither at the distant site even with its own AI 120 m from the source. Moving the slot reversed which site lost delivery. In full-detail v1.25 the bus delivered all eight missing remote events, and the nearby listener acquired the expected alert. This is a dedicated-plus-HC result.

**Check the actor on its owner.** A remote scripted stop gave the issuer a local group callback while the owner retained MOVE. Across migration an actor could then walk to that point while showing STOP. The first member's Local callback also preceded agreement on group locality. These are counterexamples to making movement hand-back depend on one event or label.

**Use knowledge callbacks only as a reason to look again locally.** A replica gained a sight time while its owner remained unaware. The first callback could precede all the useful fields, and a later personal sighting, loss or reacquisition could be silent. A civilian also generated callbacks. See [the split-view control](#whose-sighting-is-it) and [the personal sighting test](#a-new-personal-sighting-of-a-known-subject).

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

The first fresh `suite -k test_hc_locality --hc --timeout 180` connected and transferred both cover actors but failed the hop setup on the server with `actual=busy animation`. The [hop guard](../../addons/main/lib/hop.sqf) admits animation prefixes `amov` and `aidl` here. The RPT lacks the actual animation. An unchanged fresh repeat passed 1/1, including the hop transfer. Both had zero harness script errors or warnings. Keep the first failure separate. The stock startup logs include the harness-allowlisted Linux pre-init content message, animation config warnings and offline Steam and ifconfig diagnostics. Check new logs against this background.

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

**Accounting.** Across 28 accepted missions on this host, 15 native and 13 normal, there were 90 fresh observer groups, 704 marked receiver rows and 1,064 paired state checks. The reader matched all 230 events to a subject and a marked trial. No receiver had more than one such event per trial. The four groups in the misplaced reversed mission and two earlier pilot missions are excluded. These counts describe the mix of controls. Treat the group as shared by its two members and receivers, with timing and environment shared across groups within a mission. Short comparisons began at `ee2aa5c` and `2599709`. The consolidated fixture is at `b983142`. It adds checks to the original short cases, including subject position and the separate next-frame inspection.

**Verdict for knowledge.** High confidence in these counterexamples under the tested build and scenes. An isolated owner-side trial could record group and subject as a reason to recheck eligible local members later. Keep the cause and time of any scripted intervention. Preserve subsequent state checks for loss, changed sight history, side and ignored-target status. The event alone cannot implement a per-soldier contact feed or safely replace the danger FSM. No test here establishes a universal defer interval, enemy classification rule, mechanism for replicated knowledge or behaviour on a human client. No event-triggered decision was implemented.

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

The notification reader emits one row per attempted stimulus. `valid` requires the expected decrement, no unexplained extra changes over the pair, and no callbacks outside the trial windows. Mismatched identities and missing journal rows raise errors. `local` is the peer owning the source, `remote` the peer owning the listener. `far` names the north-east **site** even after slot relocation. Use `source_to_slot` for actual slot distance. `alerted` is the presence of the listener's bCombat window. Once set, it cannot count later distinct alerts. For individual callback arguments, use `from journal import load` with the events directory on the Python path. Read the returned per-machine rows in sequence order.

The orders reader pairs each trial with two receivers. `before` and `immediate` are always read on the **issuer**, `final` on the indicated receiver. `during` counts callbacks within the command block. Only the issuer has comparable frame differences. The transfer reader prints both members for each peer and sampling stage. Group labels are shared between those rows. Count labels once. `selected` identifies the subject of the remote stop or its matched idle control. `same` compares the stored plan XY with the original order point, including when planning has stopped. The first two-second native comparison recorded the released endpoint. The retained probe adds the 0.25 s series used in the repeats. `samples` is populated on the new owner at release.

The [contacts reader](probes/events/contacts.py) emits one row per marked trial per receiver. `source` owns the group and `local` indicates whether this receiver is that owner. `subject_owner` is the intended owner of the subject. Member zero is the designated observer. The four bits after the scalar in each state are group, unit, nonnegative personal sight and filtered list membership. `before` and `after` use the bordering checks. `immediate` is the local call result. `next_actor` uses a later frame where instrumented. `wait`, `first_event` and `t_*` are local seconds from request where available, otherwise from mark. `from_first` places that origin relative to this peer's first request, if any. The `t_*` fields take the first **changed sample** satisfying each condition in that trial. A change to another field can qualify. Check the ordered journal before calling it a transition. Empty cells mean no matching record. Reject missions with unrelated identities, failed controls or unmarked events. A successful reader does not require positive acquisition.

## Resume

Knowledge checks complete. Native equal and quiet controls reproduced the silent refresh. Next calibrate `UnitKilled` with the [untested drafts](probes/events/drafts/README.md). Inspect group membership, leader and state ordering on both machines. Compare against per-actor danger causes if the stimulus and queue observation can be confirmed. Then investigate `AmmoExplodedNear` separately.

Before closing, use `python3 docs/research/probes/run.py suite -k test_mp_hearing,test_ownership,test_hc_locality --hc --timeout 370` and check actual selections, zero RPT issues and HC pass. Remove this Resume section on completion, update the queue, then proceed to unstuck ablation. The utility literature review is complete. All durable evidence is in Git. Raw logs and earlier local scratch scripts are unnecessary.
