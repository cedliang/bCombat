# What happens to the next group order?

[Departure study](../../cover_departures.md) · [Earlier movement controls](../../movement_authority.md#same-point-different-obligations) · Native Arma 3 2.22.154089, Linux x64 · 17 December 2026

**An earlier personal Move alone could explain a missed group turn.** With a group travelling north under scripted `group move`, simply issuing the same point to the leader by `doMove` made it keep going north after a second `group move` west. No intervening detour, combat, STOP or addon was needed. The turn can be lost even when no hold exists at the time of the edit.

Conversely, following self after a detour lost a real private assignment. Before the diversion, both the scripted group and the private leader had MOVE, LEADER PLANNED at the north point and no active waypoint. The common fields we recorded cannot discriminate those origins. This leaves the documented [editable waypoint convention](../../../../readme.md#for-mission-makers-and-server-admins) intact. Preserve what bCombat knows about **its own** movement requests separately from ambiguous external ones.

## Controls

One fresh server per mission, no mods, CBA, opponents, clients or command hooks. In each of four missions, 32 three-person AWARE groups on a 900 m grid in VR. One leader per group. The groups share a simulation. The [probe](probe.sqf) varies the history independently of the state it reads.

- **Script** sends the group 510 m north, then changes it to a point 400 m west and 55 m north of the start at 10 s. **Waypoint** edits an existing MOVE in the same geometry. **Private** sends only the leader north and never orders a turn. **New** gives the leader a north point, then adds and activates the first group waypoint west. Its untouched control starts at rest.
- At 4 s verify the initial plan. Walk lanes also issue a personal diversion towards the point 30 m east and 25 m north of the origin. Stop and walk lanes issue `doStop` at 6 s. At 8 s either replay north with `doMove` or issue `doFollow` self. In late lanes the walk and stop are identical but the return comes at 12 s, after the turn. The point-only lane has no walk or stop. It repeats north personally at 8 s, except in New which tests just the initial personal order.
- Cross forward and reverse lane placement with and without an independent personal Move to one subordinate at 9 s. Each row below has one instance in each mission for each history. Samples at 0, 4, 6, 8, 9, 10, 12, 14 and 26 s precede any command at that instant.
- Count the expected MOVE and LEADER PLANNED within 0.1 m horizontally of the required point **at both** 14 and 26 s, with over 10 m gain along the required axis between 10 and 26 s. An early or late plan alone does not suffice. The reader prints displacement components, plan directions and the final classifications.

| Sequence | Script west | Waypoint west | Private north | New west |
| --- | ---: | ---: | ---: | ---: |
| Untouched control | 4/4 | 4/4 | 4/4 | 4/4 |
| Personal point alone | 0/4 | 0/4 | 4/4 | 2/4 |
| Stop, replay point | 0/4 | 0/4 | 4/4 | 0/4 |
| Stop, follow self | 4/4 | 4/4 | 0/4 | 4/4 |
| Walk, stop, replay point | 0/4 | 0/4 | 4/4 | 0/4 |
| Walk, stop, follow self | 4/4 | 4/4 | 0/4 | 4/4 |
| Walk, stop, replay point late | 0/4 | 0/4 | 4/4 | 0/4 |
| Walk, stop, follow self late | 4/4 | 4/4 | 0/4 | 4/4 |

All scripted and edited-route point failures still planned north at 26 s. The private follow failures had no movement plan then. **New was different.** In every point variant two of four leaders ended with the new plan. In the three stopped variants those two still planned north at 14 s. Outcomes clustered by lane placement, with the two subordinate-order conditions agreeing at the same placement. These controls cannot establish the cause of the late switches or a general failure rate. A personal point issued by a mission and one issued by bCombat can look alike to Arma. Do not infer the author's intention from either outcome.

The native sequence isolates what the command can do. It does not identify the writer of a live order, reproduce the exact terrain, simulate hidden orders under ATTACK or compare mod versions. The [live encounters](../../cover_departures.md) supply separate evidence. These are fresh tests of scripted movement and activation following the earlier work on [replay and follow](../../movement_authority.md).

## Replay

The tested [fixture](probe.sqf) is at `a9b574b` and uses the v1.27.1 harness. Use the integrated checkout with unchanged runtime, harness and probe dependencies, or use that pin with the integrated reader. The general runner defaults to a historical v1.25 harness. Select the tested baseline in this Python process. The runner checks for source drift and mounts an empty mod directory for native runs.

```sh
out=$(mktemp -d)
for arm in plain-1 partner-2 partner-1 plain-2; do
    PYTHONPATH=docs/research/probes python3 -B -c \
      'import run; run.BASE="3eaebab"; raise SystemExit(run.main())' \
      group_turn --mode native --window 26 --case "${arm%-*}" --cycles "${arm#*-}" \
      --log "$out/$arm.rpt" || exit 1
done
python3 -B docs/research/probes/group_turn/summarize.py "$out"
```

One pilot tested the two group histories. Four preliminary missions at `b6c7e34` added Private. The final four added New. The earlier group and private outcomes agreed with the corresponding final rows and are excluded from the table. All nine harness verdicts passed. The [reader](summarize.py) checks complete native logs, inputs, setup, sampling, leader locality, initial plans and STOP timing. The raw logs include normal Linux startup and stock animation notices. The host was also running the other studies, so no wall-clock timing comparison is intended.
