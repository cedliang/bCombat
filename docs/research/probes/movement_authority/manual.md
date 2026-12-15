# Short human checks for movement orders

[Investigation](../../movement_authority.md) · [Passive recorder](manual.sqf) · [Local reader](manual.py)

Use a disposable open VR mission. Keep a single group of four healthy dismounted soldiers clear of terrain, other orders, speed caps and AI locks. Put the variable name `MA_subject` on the **second** soldier. For the Zeus run, repeat with the name on the AI leader if possible. Allow squad selection and normal orders. Copy [manual.sqf](manual.sqf) to the mission folder and put this in `init.sqf` on all machines.

```sqf
[] spawn {
    waitUntil { sleep 0.1; time > 3 && { !isNil "MA_subject" } && { !isNull MA_subject } };
    [MA_subject,90] execVM "manual.sqf";
};
```

Alternatively execute `[MA_subject,90] execVM "manual.sqf";` locally on each participating peer once everyone is in position. Use one capture per subject and RPT extract. Capture the actual owner and the issuing client, plus the server or HC for an MP comparison. First use vanilla without AI mods. If testing bCombat too, use a fresh mission, record its exact build, CBA version, player-group cover setting and any reactive cover you saw. For the launch candidate identify the actual build, since both builds report 1.26.

## Play as squad leader

Put the human in slot 1. Give orders with the normal player UI. Select **only** slot 2 except at the indicated sibling step. Use distinct map features or editor markers A and B about 200 m away, in different directions. Note actual elapsed seconds, recipient, acknowledgement and any automatic cancellations. The times below are suggestions within the 90 s capture.

| Seconds | Input |
| --- | --- |
| 0–10 | Leave the soldier alone, then give Move to A. |
| 15, 20 | Repeat the same map click at A. Give Move to B. |
| 25, 30 | Give Stop, then Stop again if the UI allows it. |
| 35 | Give Return to Formation. Walk away for a few seconds. |
| 45 | Give only slot 3 a Move to A. Leave slot 2 alone. |
| 55, 65 | Give slot 2 Move to A, then Return to Formation while still travelling. |
| 70–85 | Optional separate contact run. With an already perceived contact and a genuine UI Engage order, try Move or Stop while ATTACK is displayed. Let the contact leave. Report if the assignment or ATTACK never appeared. |

For the last row use a separate run if setting up the contact would disturb the quiet baseline. A spoken line, menu selection or transient JOIN alone cannot prove acceptance. Include the actual interaction and what the soldier did. A scripted `commandMove` is a different control.

## Play as Zeus

Start with a separate **AI-led** editable group. The curator should already be assigned at recorder start. Do not remote-control the leader for this run. At about 10 s place a long MOVE waypoint at A. Around 20 s drag it to B. At 30 s append a third point C. At 40 s delete the active point. At 50 s replace or recreate a point at the same coordinates. At 60 s move the active point again. Let the group travel through 90 s. Record which points were active and which UI actions were accepted. For reliable timing a spectator can note the times.

Optional MP replay after a JIP or HC transfer can show whether ownership moved during a command. Keep that separate from stable-owner play. Record server/HC ownership as observed in the local flags. Capture starts on join and cannot reconstruct prior orders. A group change ends the capture. Restart on the new group if needed.

## Repeat on the launch candidate

The quiet passes establish what the UI sends. To test [the actual launch and release](https://github.com/cedliang/bCombat/blob/23b407c/docs/plans/cover_launch_integrity.md#playtest) use fresh copies of the same mission with CBA and the exact addon build recorded. Keep an uninterrupted cover control. Start with `23b407c`, then compare a surprising result with `9ad144b`.

* On the **owner**, turn on **Enable Debug Logging** in bCombat Advanced → Diagnostics and set **Debug Levels** to `70,30` (owner, hops). Use the recorder above. The owner is where the unit and its group are both local. It can be the player client or host. The recorder's `cover` claim alone cannot distinguish travel and hold.
* A naturally triggered move is useful if the owner log confirms a request. For a repeatable timed offer on open, level VR ground, also copy [offer.sqf](offer.sqf) to the mission. This **optional intervention** asks the real executor for a spot 19 m due east. It skips busy soldiers, bypasses cover selection and creates no human command. Keep the approach free of obstacles. Never use it in a live mission. Put the block below **inside** the earlier spawn after starting the recorder. It runs once per mission. Keep ownership stable and check for a single `[MA OFFER]` record. It contains owner, mission time, local frame, subject network ID, destination, busy and admission flags.

```sqf
waitUntil { sleep 0.02; time >= 20 };
if (local MA_subject && { local group MA_subject }) then {
    [MA_subject,19] execVM "offer.sqf";
};
```

1. **Squad leader, SP or hosted.** Enable Reactive Cover Under Fire and Reactive Cover for Player Squads. Start from a free subordinate following the player, with the group facing east. Leave the first offer alone. In fresh runs order Move in the opposite direction, Stop, or Return to Formation with the normal UI at about 20 s mission time. Use one input per run. Start the capture well before mission time 20. A soldier on an existing personal Move can be refused at admission. Keep this as a separate negative control. Do not relax player permissions to manufacture a pending request. Try an eligible follower receiving regroup without a parent change. Try 8 in place of 19 for a short offer and check **Direct Cover Hops** both on and off. Confirm the actual method. Watch the first few metres, stance, later order and any residual Stop.
2. **Zeus, dedicated or HC.** Record the AI leader and direct the group far north before the offer. For the first pass drag the active point far west **during a confirmed hold**, then move it again after release. For another pass change it near submission and repeat the later turn. Record actual waypoint, cohesion and the release command. Following the old point after the second turn is the important failure. A human drag may never meet the one-frame timing of the scripted reproduction.
3. **Classify from logs.** Separate no request, refused admission, `requested` then `abandoned` without movement, `moving` or hop start before the UI change, `holding`, and `released`. Record any ambiguity in same-frame ordering. A live hop exercises a different check. The offer time is a cue, with no guarantee that a UI order will fall in the pre-issue window. In-flight and missing-request trials must stay out of a pre-issue success rate.

For a short first return, prioritise the quiet squad sequence, one uninterrupted offer and the two-turn Zeus test. Keep takeover, JIP, genuine Engage during ATTACK and a temporary PATH lock on a subsequent halt request as separate follow-ups. The timed offer deliberately skips existing holds.

## Send back

Return the lines containing `[BCMA]` from each relevant RPT, from `start` to `end`, plus a short timeline of human inputs, role, topology, build, actual behaviour and unexpected cancellations. For candidate trials include matching `[MA OFFER]`, owner and hop lines for this soldier. Keep each run separate. No entire RPT, profile names or server credentials are needed. This optional reader checks sequence numbers on each machine and prints the event edges. The CSV keeps every sample. Match a single subject and build across peers. With different builds or mods on different machines, read the files separately and note the difference. Even identical network IDs can recur in a different mission.

```sh
python3 docs/research/probes/movement_authority/manual.py server.rpt client.rpt
python3 docs/research/probes/movement_authority/manual.py --csv server.rpt client.rpt > /tmp/authority-human.csv
```

Each row includes peer and local sequence, server and mission time, local frame, callback or sample, subject and group locality, player roles, command, plan, readiness, stop flag, formation membership, target IDs, position, speed, waypoint, bCombat claim, locks and the group's command labels. The `formationTask` column is reserved as `unread`. Calling this command produced an engine diagnostic every time on 2.22. Older probe captures may include `NOTHING` there. Compare peer-local order first. Use server time for approximate alignment. Frames are local. The observer samples command, mode and relationship edges per frame, takes a heartbeat about every 0.4 s and logs callbacks immediately. A same-mode point edit may first appear at the heartbeat. The [curator event reference](https://wiki.arma3.io/topics/Event_Handlers.html#curatorwaypointdeleted) uses a waypoint array on deletion and a group plus index on placement and edit. The recorder handles each shape and filters for the monitored group. Curator callbacks are local observations of the UI facility. An absent curator event on an AI owner does not disprove an edit.

The recorder issues no movement command. It removes its handlers on timeout, death, group change or local `BCMA_stop = true`. Keep the unit alive and in the group for a complete capture. In the automated `peers` and `remote` scenes the recorder runs on server and HC, exercises command observations and shuts down early. Neither process has a human interface. Curator callbacks and genuine player orders remain unverified.
