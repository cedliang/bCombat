# Two short human checks

[Investigation](../../movement_authority.md) · [Passive recorder](manual.sqf) · [Local reader](manual.py)

Use a disposable open VR mission. Keep a single group of four healthy dismounted soldiers clear of terrain, other orders, speed caps and AI locks. Put the variable name `MA_subject` on the **second** soldier. For the Zeus run, repeat with the name on the AI leader if possible. Allow squad selection and normal orders. Copy [manual.sqf](manual.sqf) to the mission folder and put this in `init.sqf` on all machines.

```sqf
[] spawn {
    waitUntil { sleep 0.1; time > 3 && { !isNil "MA_subject" } && { !isNull MA_subject } };
    [MA_subject,90] execVM "manual.sqf";
};
```

Alternatively execute `[MA_subject,90] execVM "manual.sqf";` locally on each participating peer once everyone is in position. Use one capture per subject and RPT extract. Capture the owning server or HC and the human client. First use vanilla without AI mods. If testing bCombat too, use a fresh mission, record its exact build, CBA version, player-group cover setting and any reactive cover you saw. For the launch candidate identify the actual build, since both builds report 1.26.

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

## Send back

Return the lines containing `[BCMA]` from each relevant RPT, from `start` to `end`, plus a short timeline of human inputs, role, topology, build, actual behaviour and unexpected cancellations. Separate different runs. No entire RPT, profile names or server credentials are needed. This optional reader checks sequence numbers on each machine and prints the event edges. The CSV keeps every sample.

```sh
python3 docs/research/probes/movement_authority/manual.py server.rpt client.rpt
python3 docs/research/probes/movement_authority/manual.py --csv server.rpt client.rpt > /tmp/authority-human.csv
```

Each row includes peer and local sequence, server and mission time, local frame, callback or sample, subject and group locality, player roles, command, plan, readiness, stop flag, formation membership, target IDs, position, speed, waypoint, bCombat claim, locks and the group's command labels. Compare peer-local order first. Use server time for approximate alignment. Frames are local. The observer samples command, mode and relationship edges per frame, takes a heartbeat about every 0.4 s and logs callbacks immediately. A same-mode point edit may first appear at the heartbeat. Curator callbacks are local observations of the UI facility. An absent curator event on an AI owner does not disprove an edit.

The recorder issues no movement command. It removes its handlers on timeout, death, group change or local `BCMA_stop = true`. Keep the unit alive and in the group for a complete capture. In the automated `peers` and `remote` scenes the recorder runs on server and HC, exercises command observations and shuts down early. Neither process has a human interface. Curator callbacks and genuine player orders remain unverified.
