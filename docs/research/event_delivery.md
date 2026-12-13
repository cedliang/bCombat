# Engine event delivery and locality

[Research queue](README.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Deferred engine integration](../decision_roadmap.md#5-deferred-opportunities) · [Probe](probes/events/probe.sqf)

## Answer

**In progress.** Both source and remote callback registrations worked at the pilot distance on the native server and HC. Distance, loaded modes and other event families remain under test.

## Decision and prior evidence

Can an AI owner observe the same engine event directly wherever the originating actor lives? Alternatives include source-local delivery, delivery to both machines, event-specific filtering and delivery tied to distance or replication. A working relay can mask missing callbacks. A failed stimulus, absent handler or a failed locality transfer can masquerade as missing delivery.

- The [hearing test](../../tools/test_harness/bcombat_test.VR/tests/test_mp_hearing.sqf) produces real simulation events and checks alertness in both directions. The [release handlers](../../addons/main/lib/event_handlers.sqf) send `bcombat_gunshot` through CBA under owner, eligibility, detail and per-source time gates. [Class and CBA handlers](../../addons/main/XEH_postInit.sqf) are installed on both machines. A listener can receive the relay without ever seeing a remote native callback. The [older proposal](../checkpoint_roadmap_2026_12.md) speculates that native callbacks could remove the relay.
- [Stop ownership](../command_ownership.md) already has dedicated-only evidence of a group `CommandChanged` without a member identifier. [Movement traces](movement_semantics.md) show that two distinct orders can expose the same command. [Engine knowledge](engine_knowledge.md) shows that fields need not change together. Test which information is actually available in a callback before proposing it as a trigger.

Begin with paired Fired and FiredMan observations. Reverse ownership, vary the distance to the AI listener and to the HC slot independently, then compare with a passive tap on the existing relay. Stop per family with an owner-by-receiver matrix, counterexamples and the case for or against a further trial. No changes to the relay, FSM or production listeners. Neither process represents a hosted server or human client.

**Documentation leads only.** Bohemia lists [UnitKilled as a group event in 2.18](https://dev.arma3.com/post/spotrep-00115) and [AmmoExplodedNear as an entity event in 2.22](https://dev.arma3.com/post/spotrep-00120). Indexed excerpts of the [event reference](https://community.bistudio.com/wiki/Arma_3%3A_Event_Handlers) give candidate signatures and warn that remote [FiredMan](https://community.bistudio.com/wiki/Arma_3%3A_Event_Handlers#FiredMan) delivery can depend on the camera. Direct page retrieval was unavailable. Treat those as hypotheses. An HC slot, a local AI and a rendering camera are distinct. These tests do not establish a camera threshold.

## Measurement contract

[One isolated mission](probes/README.md) per invocation. Arma 3 2.22.154089 Linux x64 dedicated and one genuine HC on the same host and loopback. Regular, VR at noon, no interfaces or people. One worker, including both processes. Other jobs active. Native has neither CBA nor bCombat on either peer. Normal uses CBA 3.20.0.261124 and v1.25 with the release defaults. Detail changes degradation distance to −1 locally on both peers for the mission. The boot records include product and addon state. The connection is essential. A solo dedicated server cannot answer this question.

- [The coordinator](probes/events/probe.sqf) waits for HC ownership and addresses each request to an explicit machine. It requires a response carrying that machine's identity and the same request number. The transfer must succeed before observations are admitted. Each peer resolves the network identities and checks actual locality. An attachment row on each machine lists the installed handlers. They are detached before deletion.
- [Each peer](probes/events/node.sqf) keeps its own memory journal with machine, monotonic sequence number, pair, trial, event kind, simulation time, frame number, machine uptime and payload. The peer returns a batch on request. RPT timestamps are therefore flush times. [Validation](probes/events/journal.py) checks both boot records, contiguous sequences, final row counts, acknowledgements and local time order. A quiet receiver is meaningful only after that verification.
- Clock observations from the client are bracketed by server request and reply. Frame counters and uptimes are process-specific. Simulation clocks are sampled separately. No cross-machine subtraction or one-way latency claim is required to match observations. Local event order and callback state are reported within one journal. A worker's scheduling and network properties here cannot stand in for human client timing.

## Paired Fired and FiredMan notifications

[Scene](probes/events/paired.sqf) and [per-machine code](probes/events/notifications.sqf). One AI source, one listener owned by the opposite machine, then the roles reverse with fresh actors. The HC owns one group after a real server transfer. The server owns the other. Install both object handlers directly **on the same source replica** on each peer after the transfer. These are independent of the class handler and CBA. In loaded arms a separate passive subscription counts the existing `bcombat_gunshot` bus on both machines. No synthetic callback or manual relay. Compare pre- and post-event listener state separately on its owner.

The near and far sites are [1050, 1200] and [7100, 5400] in VR XY. HC1 is at [1000, 1000]. The paired AI listener is 120 or 1600 m north of the source. This crosses the slot distance with the source-to-listener distance. The pilot uses only the near site with a 120 m separation. Each pair is alone. The actors cannot move, face away from one another and have no autonomous target selection. The stock game stimulus is the one used by the MP hearing fixture. Check for a single count decrement on the source owner, independent of EH receipt. A locally recorded ordinal associates a live event object across paired notifications in that process only. Compare argument types, localities, sequence order, frame, registration order, receipt on the other peer and relay count separately.

A quiet pre-period precedes the first trial. The server marks the trial on both peers before the owner acts. After observing the source's state change, wait the requested window and read back both actors. One extra quiet second follows the last marked trial. Events recorded outside the numbered windows are reported as unexpected. A missing notification is bounded by this observation period. Negative checks concern the handler attached to the source replica, without inferring that another object event would also be absent.

**Pilot.** Two stimuli, one per owner. Each decremented the source count by one. Both native handlers ran once locally and once remotely per stimulus (four deliveries per handler including both owners). They agreed on the event object within each peer. FiredMan preceded Fired in the same local frame. The first trial used owner 2 and HC 4. Server time at the first callback read 8.862 s and HC simulation time read 8.749 s. That ordering alone would give a nonsensical negative transit time. The two processes also had different uptimes and frame numbers.

## Resume

The native pilot passed in both directions. Reproduce with `python3 docs/research/probes/run.py events --mode native --case pilot --hc --window 2 --log /tmp/events.rpt`, then `python3 docs/research/probes/events/summarize.py /tmp/events.rpt`. Next compare `grid` with `--cycles 2 --window 1.5 --timeout 260` under native and detail. No temporary changes to release files.
