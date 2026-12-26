# Who ends the stride of a soldier who is taken twice

[Back from the corner routine](../../../plans/corner_routine.md#a-brake-that-was-given-up) · [the pose that comes late](../framework_compatibility/README.md)

A soldier is claimed in the middle of a direct hop (captive, or his animation locked) and nobody gives him a pose. bCombat waits half a second and then ends its own stride. What if he has been attached to something, or a remote-control module has him, by then? `brake_release.sqf` compares the brake as master has it, one that is given up in that case, and one that waits for his release, 10 s at most. It also asks whether the brake that comes at once should be given up for such a soldier. `stride_release.sqf` asks the same of a driven step.

```bash
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/brake_release/brake_release.sqf 6 --ref <revision> --timeout 240 --out <folder>
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/brake_release/stride_release.sqf 2 --ref <revision> --timeout 240 --out <folder>
```

VR, engine 2.22.154089, 26 December 2026, on the mod of `3c153432`, six soldiers a case. The probes make the variants they compare from the mod's own function, so they run on later builds too. He was taken 0.25 s after the claim and let go at 1.25 s. The module is stood in for by its owner variable on the soldier: nobody controlled him.

**Metres from where he was let go, after 3 s and after 20 s:**

| Claimed, then taken | As on master | Given up | Waits for the release |
| --- | --- | --- | --- |
| Animation locked, attached | 0, 0 | 8.8, **58.7, still running** | 0.6 to 1.2, stands |
| Animation locked, module | 0, 0 | 8.8 to 9.4, **59, still running** | 0.6 to 1.2, stands |
| Captive, attached | 0, 0 | 8.8, **15 to 18** | 0.7, stands |
| Captive, module | 0, 0 | 8.8, **15 to 17** | 0.7 to 1.3, stands |
| Both, attached, and all of it ends together | 0, 0 | 8.8, **15 to 17** | 0.7, stands |

An order given after the 20 s, with everything unlocked, was carried out by all of them.

**Poses that stood, of six** (hands up, animation locked, captive and attached):

| Pose given | As on master | Given up | Waits for the release |
| --- | --- | --- | --- |
| With the attachment, 0.25 s after the claim | 6 | 6 | 6 |
| 0.4 s after the claim | 3 | 6 | 6 |
| As he is let go | 6 | 6 | **0** |

The 3 of 6 is the [known blind spot](../../../plans/framework_guards.md#the-pose-that-comes-late) of a pose sent just before the brake. Waiting moves that spot to the moment of release, where a framework that sets a man down is likely to give its pose.

**The brake that comes at once,** for a soldier who is not claimed, only attached or under a module, as something of bCombat's own ends his run in that frame: with it he stands, 12 of 12. Given up, he runs on 15 to 18 m after his release, 12 of 12. A pose sent in that same frame is lost with the brake and starts without it, 12 and 12.

**A driven step,** soldier attached or under a module in his stride, nothing locked, four a case: with nothing played on him he walked on 4.9 to 5.1 m after his release, 8 of 8. With the stride ended half a second after he was taken 0 of 8 moved. A pose sent as he was taken stood in both, 8 of 8 each.
